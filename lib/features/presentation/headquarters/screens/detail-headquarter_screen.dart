import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:bibflip_mobile_app/features/data/models/headquarters/headquarter_response.dart';
import 'package:bibflip_mobile_app/features/data/repositories/headquarter_repository.dart';
import '../../../../core/constants/api_client.dart';
import '../../../data/models/cubicles/cubicle_response.dart';
import '../../../data/repositories/cubicle_repository.dart';
import '../../../../features/services/secure_storage.dart';
import '../../../../features/services/cubicle_storage.dart';
import 'package:http/http.dart' as http;

import '../../map/map_screen.dart';
import 'reservation-modal_screen.dart';

class DetailHeadquarterScreen extends StatefulWidget {
  final int headquarterId;
  final HeadquarterRepository repository;
  final HeadquarterResponse? headquarter;
  final CubicleRepository? cubicleRepository;

  const DetailHeadquarterScreen({
    super.key,
    required this.headquarterId,
    required this.repository,
    this.headquarter,
    this.cubicleRepository,
  });

  @override
  State<DetailHeadquarterScreen> createState() => _DetailHeadquarterScreenState();
}

class _DetailHeadquarterScreenState extends State<DetailHeadquarterScreen> {
  bool _isLoading = true;
  bool _isLoadingTables = true;
  HeadquarterResponse? _headquarter;
  List<CubicleResponse> _tables = [];
  String? _errorMessage;
  String? _tablesErrorMessage;
  late final CubicleRepository _tableRepository;
  String _selectedCapacity = 'Select';
  String _selectedZone = 'Select';

  static const Color primaryColor = Color(0xFF8B5A3C);
  static const Color backgroundColor = Color(0xFFF5F5F5);
  static const Color textSecondaryColor = Color(0xFF666666);
  static const double cardBorderRadius = 12.0;

  List<CubicleResponse> _allCubicles = [];

  @override
  void initState() {
    super.initState();

    _tableRepository = widget.cubicleRepository ?? CubicleRepository(
        apiClient: ApiClient(
          httpClient: http.Client(),
          secureStorage: SecureStorage(storage: const FlutterSecureStorage()),
          baseUrl: 'https://bibflip-api-platform.azurewebsites.net',
        ),
        cubicleStorage: CubicleStorage(storage: const FlutterSecureStorage())
    );

    if (widget.headquarter != null) {
      _headquarter = widget.headquarter;
      _isLoading = false;
      _loadTables();
    } else {
      _loadHeadquarterDetails();
    }
  }

  Future<void> _loadHeadquarterDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // El repositorio ahora retorna directamente Map<String, dynamic>
      final jsonData = await widget.repository.getHeadquarterByHeadquarterId(
          widget.headquarterId.toString()
      );
      
      if (!mounted) return;
      
      setState(() {
        _headquarter = HeadquarterResponse.fromJson(jsonData);
        _isLoading = false;
      });
      
      _loadTables();
    } catch (e/*, stackTrace*/) {
      // print('Error detallado: $e');
      // print('Stack trace: $stackTrace');
      
      if (!mounted) return;
      
      setState(() {
        _errorMessage = 'Error al cargar los detalles: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTables() async {
    if (!mounted) return;

    setState(() {
      _isLoadingTables = true;
      _tablesErrorMessage = null;
    });

    try {
      final data = await _tableRepository.getCubiclesByHeadquarterId(
          widget.headquarterId.toString()
      );
      
      if (!mounted) return;
      
      final tables = data.map((item) => CubicleResponse.fromJson(item)).toList();

      setState(() {
        _allCubicles = tables;
        _applyFilters();
        _isLoadingTables = false;
      });
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _tablesErrorMessage = e.toString();
        _isLoadingTables = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _tables = _allCubicles.where((table) {
        bool matchesCapacity = _selectedCapacity == 'Select' ||
            table.seats.toString() == _selectedCapacity;

        bool matchesZone = _selectedZone == 'Select' ||
            table.zone == _selectedZone;

        return matchesCapacity && matchesZone;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: primaryColor),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.pop(context);
            } else {
              // Si no hay nada en el stack, volver a la pantalla de sedes
              context.go('/headquarters');
            }
          },
        ),
        title: Text(
          _headquarter?.name ?? 'Detalles de Sede',
          style: const TextStyle(
            color: primaryColor,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
            )
          : _errorMessage != null
              ? _buildErrorView()
              : _buildHeadquarterDetails(),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 180,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE0D5),
        borderRadius: BorderRadius.circular(cardBorderRadius),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.school,
            size: 48,
            color: primaryColor,
          ),
          const SizedBox(height: 8),
          Text(
            _headquarter?.name ?? "Sede Bib Flip",
            style: const TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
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
              'Error al cargar la sede',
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
              onPressed: _loadHeadquarterDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text('Reintentar'),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildHeadquarterDetails() {
    if (_headquarter == null) {
      return const Center(
          child: Text('No se encontraron detalles de la sede')
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          _buildImagePlaceholder(),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Información:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MapScreen(
                                headquarter: _headquarter!
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.map, size: 16, color: Colors.white),
                      label: const Text(
                        'Ver en mapa',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6
                        ),
                        minimumSize: const Size(10, 32),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                    Icons.location_on_outlined,
                    _headquarter!.streetAddress
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    'Capacidad:',
                    _selectedCapacity,
                    ['Select', '2', '4', '6', '8'],
                    (value) {
                      setState(() {
                        _selectedCapacity = value!;
                        _applyFilters();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDropdown(
                    'Zona:',
                    _selectedZone,
                    ['Select', 'pabellón principal', 'pabellón B', 'pabellón C'],
                    (value) {
                      setState(() {
                        _selectedZone = value!;
                        _applyFilters();
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          _isLoadingTables
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                  ),
                )
              : _tablesErrorMessage != null
                  ? _buildTablesErrorView()
                  : _buildTablesList(),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: primaryColor,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: textSecondaryColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE0E0E0)),
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down, size: 20),
              itemHeight: 48,
              style: const TextStyle(fontSize: 13, color: Colors.black),
              items: items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    style: TextStyle(
                      color: item == 'Select'
                          ? const Color(0xFF999999)
                          : Colors.black,
                    ),
                  ),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTablesErrorView() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            size: 48,
            color: Color(0xFFE57373),
          ),
          const SizedBox(height: 16),
          const Text(
            'No se pudieron cargar los cubículos',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFFD32F2F),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ocurrió un error inesperado. Por favor, intenta nuevamente.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: textSecondaryColor,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadTables,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTablesList() {
    if (_tables.isEmpty) {
      return _buildEmptyTablesMessage();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.95,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: _tables.length,
        itemBuilder: (context, index) {
          final table = _tables[index];
          return Card(
            margin: EdgeInsets.zero,
            elevation: 3,
            color: const Color(0xFFF1ECE6),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Cubículo #${table.cubicleNumber}",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Capacidad: ${table.seats} personas",
                    style: const TextStyle(fontSize: 13),
                  ),
                  Text(
                    "Zona: ${table.zone}",
                    style: const TextStyle(fontSize: 13),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => ReservationModal(
                            cubicleId: table.id,
                            cubicleName: "Cubículo #${table.cubicleNumber}",
                            capacity: table.seats,
                            zone: table.zone,
                          ),
                        );
                        if (kDebugMode) {
                          print('Table ID: ${table.id}, Cubicle Number: ${table.cubicleNumber}');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.brown,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        "Reservar",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyTablesMessage() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.table_bar,
            size: 48,
            color: Color(0xFFCCB3A2),
          ),
          const SizedBox(height: 16),
          const Text(
            'No hay cubículos disponibles',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedCapacity != 'Select' || _selectedZone != 'Select'
                ? 'Prueba con otros filtros de búsqueda'
                : 'En este momento no hay cubículos disponibles en esta sede',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: textSecondaryColor,
            ),
          ),
        ],
      ),
    );
  }
}