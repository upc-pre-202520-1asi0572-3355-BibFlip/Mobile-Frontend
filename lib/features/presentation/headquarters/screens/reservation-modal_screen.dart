import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:bibflip_mobile_app/core/constants/api_client.dart';
import 'package:bibflip_mobile_app/features/data/models/bookings/booking_request.dart';
import 'package:bibflip_mobile_app/features/data/repositories/booking_repository.dart';
import 'package:bibflip_mobile_app/features/services/booking_storage.dart';
import 'package:bibflip_mobile_app/features/services/secure_storage.dart';

import '../../../data/repositories/auth_repository.dart';


class ReservationModal extends StatefulWidget {
  final int cubicleId;
  final String cubicleName;
  final int capacity;
  final String zone;

  const ReservationModal({
    super.key,
    required this.cubicleId,
    required this.cubicleName,
    required this.capacity,
    required this.zone,
  });

  @override
  State<ReservationModal> createState() => _ReservationModalState();
}

class _ReservationModalState extends State<ReservationModal> {
  DateTime _selectedDate = DateTime.now();
  String? _selectedSlot;
  int? _selectedSlotId;
  bool _isLoading = false;
  bool _isLoadingSlots = false;
  List<dynamic> _availableSlots = [];
  String? _errorMessage;
  late final BookingRepository _repository;
  late final AuthRepository _authRepository;

  @override
  void initState() {
    super.initState();

    // Inicializar datos de localización
    initializeDateFormatting('es_ES', null).then((_) {
      final secureStorage = SecureStorage(storage: FlutterSecureStorage());

      _repository = BookingRepository(
          apiClient: ApiClient(
            httpClient: http.Client(),
            secureStorage: secureStorage,
            baseUrl: 'https://bibflip-api-platform.azurewebsites.net',
          ),
          bookingStorage: BookingStorage(storage: FlutterSecureStorage())
      );

      // Inicializar el repositorio de autenticación
      _authRepository = AuthRepository(
        secureStorage: secureStorage,
        apiClient: ApiClient(
          httpClient: http.Client(),
          secureStorage: secureStorage,
          baseUrl: 'https://bibflip-api-platform.azurewebsites.net',
        ),
      );

      _loadAvailableSlots();
    });
  }

  Future<void> _loadAvailableSlots() async {
    setState(() {
      _isLoadingSlots = true;
      _errorMessage = null;
      _selectedSlot = null;
      _selectedSlotId = null;
    });

    try {
      // Formato de fecha YYYY-MM-DD
      String formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate);

      // Llamar al método correcto del repositorio
      final slots = await _repository.getCubicleScheduleByIdAndDate(
          widget.cubicleId.toString(), formattedDate);

      setState(() {
        // ignore: unnecessary_type_check
        _availableSlots = slots is List ? slots : [];
        _isLoadingSlots = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al cargar los horarios: $e';
        _isLoadingSlots = false;
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      locale: const Locale('es', 'ES'),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF8B5A3C)),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadAvailableSlots();
    }
  }

  Future<void> _confirmReservation() async {
    if (_selectedSlotId == null) {
      setState(() {
        _errorMessage = 'Por favor, selecciona un horario';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Obtener el usuario actual y su ID
      final currentUser = await _authRepository.getCurrentUser();
      final clientId = currentUser?.id ?? 0;

      // Verificar que tenemos un ID válido
      if (clientId == 0) {
        throw Exception('No se pudo obtener el ID del usuario');
      }

      String formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate);

      final bookingRequest = BookingRequest(
        userId: clientId,
        cubicleId: widget.cubicleId,
        bookingDate: formattedDate,
        slotIds: [_selectedSlotId!],
      );

      await _repository.createBooking(bookingRequest);

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reserva confirmada correctamente'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al confirmar la reserva: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título y botón de cierre
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Reservar cubiculo',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B5A3C),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Información de el cubiculo
              const Text(
                'Información de el cubiculo:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _buildInfoRow('Cubiculo:', widget.cubicleName),
              _buildInfoRow('Capacidad:', '${widget.capacity} personas'),
              _buildInfoRow('Zona:', widget.zone),
              const SizedBox(height: 16),

              // Selector de fecha
              const Text(
                'Selecciona una fecha:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _selectDate(context),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat('EEEE d, MMMM yyyy', 'es_ES').format(_selectedDate),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black,
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today,
                        size: 20,
                        color: Color(0xFF8B5A3C),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Selector de horario
              const Text(
                'Selecciona un horario:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _buildSlotsSection(),

              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 24),

              // Botón de confirmación
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _confirmReservation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5A3C),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Confirmar reserva',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotsSection() {
    if (_isLoadingSlots) {
      return const Center(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8B5A3C)),
            ),
          )
      );
    }

    if (_availableSlots.isEmpty) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE0E0E0)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'No hay horarios disponibles para esta fecha',
          style: TextStyle(color: Color(0xFF666666)),
        ),
      );
    }

    return Container(
      height: 160,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE0E0E0)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _availableSlots.length,
        itemBuilder: (context, index) {
          final slot = _availableSlots[index];
          final slotText = "${slot['startTime']} - ${slot['endTime']}";
          final slotId = slot['id'];
          final isAvailable = slot['status'] == 'AVAILABLE';

          return RadioListTile<String>(
            title: Text(
              slotText,
              style: TextStyle(
                color: isAvailable ? Colors.black : Colors.grey,
              ),
            ),
            value: slotText,
            groupValue: _selectedSlot,
            activeColor: const Color(0xFF8B5A3C),
            onChanged: isAvailable ? (value) {
              setState(() {
                _selectedSlot = value;
                _selectedSlotId = slotId;
              });
            } : null,
          );
        },
      ),
    );
  }
}