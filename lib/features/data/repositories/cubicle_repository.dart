
import 'package:bibflip_mobile_app/features/services/cubicle_storage.dart';

import '../../../core/constants/api_client.dart';

class CubicleRepository {
  final ApiClient apiClient;

  final CubicleStorage cubicleStorage;

  CubicleRepository({
    required this.apiClient,
    required this.cubicleStorage,
  });

  // Métodos para manejar los cubiculos

  //Obtiene una lista de cubiculos por su sede. /api/v1/cubicles/headquarter/{headquarterId}
  Future<List<dynamic>> getCubiclesByHeadquarterId(String headquarterId) async {
    try {
      // Corrige la ruta - asegúrate que coincida con el endpoint real
      final response = await apiClient.get('/api/v1/cubicles/headquarter/$headquarterId');

      // Si la respuesta está vacía, devolver una lista vacía
      if (response == null) return [];

      return response is List ? response : [];
    } catch (e) {
      // Mejorar el mensaje de error para depuración
      print('Error detallado: $e');
      throw Exception('Error al obtener los cubiculos por sede: $e');
    }
  }

  //Obtiene los horarios de un cubiculo por su ID. /api/v1/cubicles/{cubicleId}/schedule
  Future<dynamic> getCubicleScheduleByCubicleId(String cubicleId) async {
    try {
      final response = await apiClient.get('/api/v1/cubicles/$cubicleId/schedule');
      final schedule = response; // Asumiendo que la respuesta ya está decodificada

      // Guardar el horario de el cubiculo específica en el almacenamiento
      await cubicleStorage.saveCubicle(cubicleId, schedule.toString());

      return schedule;
    } catch (e) {
      throw Exception('Error al obtener el horario de el cubiculo: $e');
    }
  }

  // Obtiene la lista de todas los cubiculos.
  Future<List<dynamic>> getCubicles() async {
    try {
      // La respuesta ya viene decodificada del apiClient
      final List<dynamic> cubicles = await apiClient.get('/api/v1/cubicles');

      // Guardar la lista de cubiculos en el almacenamiento
      await cubicleStorage.saveCubicles(cubicles.toString());

      return cubicles;
    } catch (e) {
      throw Exception('Error al obtener los cubiculos: $e');
    }
  }

  // Obtiene un cubículo específico por su ID.
  Future<dynamic> getCubicleByCubicleId(String cubicleId) async {
    try {
      final response = await apiClient.get('/api/v1/cubicles/$cubicleId');
      final cubicle = response; // Asumiendo que la respuesta ya está decodificada

      // Guardar el cubículo específico en el almacenamiento
      await cubicleStorage.saveCubicle(cubicleId, cubicle.toString());

      return cubicle;
    } catch (e) {
      throw Exception('Error al obtener el cubículo: $e');
    }
  }


}
