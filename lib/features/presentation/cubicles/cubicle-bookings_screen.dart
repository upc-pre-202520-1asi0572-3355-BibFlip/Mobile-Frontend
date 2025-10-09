import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:bibflip_mobile_app/core/constants/api_client.dart';
import 'package:bibflip_mobile_app/features/services/booking_storage.dart';
import 'package:bibflip_mobile_app/features/services/secure_storage.dart';
import 'package:bibflip_mobile_app/features/services/booking_notifications_service.dart';
import 'package:bibflip_mobile_app/features/data/repositories/booking_repository.dart';
import 'package:bibflip_mobile_app/features/data/repositories/auth_repository.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  bool _isLoading = true;
  List<dynamic> _bookings = [];
  String? _errorMessage;
  late final BookingRepository _bookingRepository;
  late final AuthRepository _authRepository;

  @override
  void initState() {
    super.initState();
    _initializeRepositories();
    _loadBookings();
  }

  void _initializeRepositories() {
    final secureStorage = SecureStorage(storage: const FlutterSecureStorage());
    final apiClient = ApiClient(
      httpClient: http.Client(),
      secureStorage: secureStorage,
      baseUrl: 'https://bibflip-api-platform.azurewebsites.net',
    );

    _bookingRepository = BookingRepository(
      apiClient: apiClient,
      bookingStorage: BookingStorage(storage: const FlutterSecureStorage()),
    );

    _authRepository = AuthRepository(
      secureStorage: secureStorage,
      apiClient: apiClient,
    );
  }

  Future<void> _loadBookings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = await _authRepository.getCurrentUser();
      final clientId = currentUser?.id.toString() ?? "";

      if (clientId.isEmpty) {
        throw Exception('No se pudo obtener el ID del usuario');
      }

      final bookings = await _bookingRepository.getBookingsByClientId(clientId);

      if (!mounted) return;

      // Filtrar: ocultar reservas vencidas hace más de 6 horas
      final filteredBookings = bookings.where((booking) {
        return !_shouldHideBooking(booking['bookingDate'], booking['bookingSlots']);
      }).toList();

      // Ordenar: activas primero, luego vencidas, ambas por endTime descendente
      filteredBookings.sort((a, b) {
        final isAExpired = _isBookingExpired(a['bookingDate'], a['bookingSlots']);
        final isBExpired = _isBookingExpired(b['bookingDate'], b['bookingSlots']);

        // Si uno es activo y otro vencido, el activo va primero
        if (isAExpired != isBExpired) {
          return isAExpired ? 1 : -1;
        }

        // Ambos activos o ambos vencidos: ordenar por endTime descendente
        final slotsA = a['bookingSlots'] as List<dynamic>? ?? [];
        final slotsB = b['bookingSlots'] as List<dynamic>? ?? [];

        if (slotsA.isEmpty || slotsB.isEmpty) {
          return 0;
        }

        final endTimeA = slotsA.last['endTime'] as String?;
        final endTimeB = slotsB.last['endTime'] as String?;

        if (endTimeA == null || endTimeB == null) {
          return 0;
        }

        final dateA = DateTime.parse(a['bookingDate'] ?? '2000-01-01');
        final dateB = DateTime.parse(b['bookingDate'] ?? '2000-01-01');

        final timePartsA = endTimeA.split(':');
        final hourA = int.parse(timePartsA[0]);
        final minuteA = int.parse(timePartsA[1]);
        final endDateTimeA = DateTime(dateA.year, dateA.month, dateA.day, hourA, minuteA);

        final timePartsB = endTimeB.split(':');
        final hourB = int.parse(timePartsB[0]);
        final minuteB = int.parse(timePartsB[1]);
        final endDateTimeB = DateTime(dateB.year, dateB.month, dateB.day, hourB, minuteB);

        // Más reciente primero (descendente)
        return endDateTimeB.compareTo(endDateTimeA);
      });

      setState(() {
        _bookings = filteredBookings;
        _isLoading = false;
      });

      // Programar notificaciones para reservas activas
      final notificationService = BookingNotificationService();
      for (var booking in filteredBookings) {
        final slots = booking['bookingSlots'] as List<dynamic>? ?? [];
        if (slots.isNotEmpty) {
          final startTime = slots.first['startTime'] as String?;
          if (startTime != null) {
            await notificationService.scheduleBookingReminders(
              bookingId: booking['id'],
              cubicleNumber: booking['cubicleNumber'].toString(),
              headquarterName: 'Cubículo #${booking['cubicleNumber']}',
              bookingDate: booking['bookingDate'],
              startTime: startTime,
            );
          }
        }
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  String _formatBookingDate(String? date) {
    if (date == null || date.isEmpty) {
      return 'Fecha no disponible';
    }

    try {
      final dateTime = DateTime.parse(date);
      final formatter = DateFormat('EEEE d, MMMM yyyy', 'es_ES');
      return formatter.format(dateTime);
    } catch (e) {
      return date;
    }
  }

  String _formatSlots(List<dynamic>? slots) {
    if (slots == null || slots.isEmpty) {
      return 'Sin horarios';
    }

    return slots
        .map((slot) => '${slot['startTime']} - ${slot['endTime']}')
        .join(', ');
  }

  bool _isBookingExpired(String? bookingDate, List<dynamic>? bookingSlots) {
    if (bookingDate == null || bookingDate.isEmpty) {
      return false;
    }

    try {
      if (bookingSlots == null || bookingSlots.isEmpty) {
        return false;
      }

      final lastSlot = bookingSlots.last;
      final endTime = lastSlot['endTime'] as String?;

      if (endTime == null || endTime.isEmpty) {
        return false;
      }

      final timeParts = endTime.split(':');
      final endHour = int.parse(timeParts[0]);
      final endMinute = int.parse(timeParts[1]);

      final reservationDateTime = DateTime.parse(bookingDate);
      final endDateTime = DateTime(
        reservationDateTime.year,
        reservationDateTime.month,
        reservationDateTime.day,
        endHour,
        endMinute,
      );

      final now = DateTime.now();
      return now.isAfter(endDateTime);
    } catch (e) {
      return false;
    }
  }

  /// Determina si una reserva debe ocultarse
  /// Una reserva se oculta si ha pasado más de 6 horas desde que terminó
  bool _shouldHideBooking(String? bookingDate, List<dynamic>? bookingSlots) {
    if (bookingDate == null || bookingDate.isEmpty) {
      return false;
    }

    try {
      if (bookingSlots == null || bookingSlots.isEmpty) {
        return false;
      }

      final lastSlot = bookingSlots.last;
      final endTime = lastSlot['endTime'] as String?;

      if (endTime == null || endTime.isEmpty) {
        return false;
      }

      final timeParts = endTime.split(':');
      final endHour = int.parse(timeParts[0]);
      final endMinute = int.parse(timeParts[1]);

      final reservationDateTime = DateTime.parse(bookingDate);
      final endDateTime = DateTime(
        reservationDateTime.year,
        reservationDateTime.month,
        reservationDateTime.day,
        endHour,
        endMinute,
      );

      final now = DateTime.now();

      // Ocultar si ha pasado más de 6 horas desde que terminó
      final sixHoursAfterEnd = endDateTime.add(const Duration(hours: 6));
      return now.isAfter(sixHoursAfterEnd);
    } catch (e) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Color(0xFF8B5A3C)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Mis Reservas',
          style: TextStyle(
            color: Color(0xFF8B5A3C),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8B5A3C)),
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorView();
    }

    if (_bookings.isEmpty) {
      return _buildEmptyView();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _bookings.length,
      itemBuilder: (context, index) {
        final booking = _bookings[index];
        return _buildBookingCard(booking);
      },
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'Error al cargar reservas',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Error desconocido',
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadBookings,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B5A3C),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text('Reintentar'),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.calendar_today,
            size: 64,
            color: Color(0xFFCCB3A2),
          ),
          const SizedBox(height: 16),
          const Text(
            'No tienes reservas',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF8B5A3C),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Aún no has hecho ninguna reserva',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(dynamic booking) {
    final bookingDate = booking['bookingDate'] ?? '';
    final cubicleNumber = booking['cubicleNumber'] ?? 'N/A';
    final headquarterName = booking['headquarterName'] ?? 'Sede desconocida';
    final slots = booking['bookingSlots'] as List<dynamic>? ?? [];
    final bookingId = booking['id'] ?? 0;
    final isExpired = _isBookingExpired(bookingDate, slots);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isExpired ? Colors.grey[50] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isExpired
            ? Border.all(color: Colors.grey[300]!, width: 1)
            : null,
        boxShadow: isExpired
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Encabezado con ID y fecha
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Reserva #$bookingId',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isExpired
                            ? Colors.grey[600]
                            : const Color(0xFF8B5A3C),
                        decoration: isExpired ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isExpired
                            ? Colors.red.shade100
                            : Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _formatBookingDate(bookingDate),
                        style: TextStyle(
                          fontSize: 12,
                          color: isExpired
                              ? Colors.red.shade700
                              : Colors.blue.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Estado de la reserva
                Row(
                  children: [
                    Icon(
                      isExpired ? Icons.check_circle : Icons.schedule,
                      size: 16,
                      color: isExpired ? Colors.red[600] : Colors.green[600],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isExpired ? 'Vencida' : 'Activa',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isExpired ? Colors.red[700] : Colors.green[700],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Información del cubículo
                Row(
                  children: [
                    Icon(
                      Icons.meeting_room,
                      size: 20,
                      color: isExpired
                          ? Colors.grey[500]
                          : const Color(0xFF8B5A3C),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cubículo #$cubicleNumber • $headquarterName',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isExpired
                              ? Colors.grey[600]
                              : Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Horarios
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 20,
                      color: isExpired
                          ? Colors.grey[500]
                          : const Color(0xFF8B5A3C),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _formatSlots(slots),
                        style: TextStyle(
                          fontSize: 14,
                          color: isExpired
                              ? Colors.grey[500]
                              : const Color(0xFF666666),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // Overlay de vencida
            if (isExpired)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red[600],
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'VENCIDA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}