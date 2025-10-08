import 'dart:convert';
import 'package:bibflip_mobile_app/core/constants/api_client.dart';
import '../../../features/services/headquarter_storage.dart';

// Esta clase se encarga de manejar las operaciones relacionadas con las sedes en la aplicación Bibflip Mobile.
class HeadquarterRepository {
  final ApiClient apiClient;
  final HeadquarterStorage headquarterStorage;

  HeadquarterRepository({
    required this.apiClient,
    required this.headquarterStorage,
  });

  // Métodos para manejar las sedes
  // Obtiene la lista de todas las sedes.
  Future<List<dynamic>> getHeadquarters() async {
    try {
      // La respuesta ya viene decodificada del apiClient
      final List<dynamic> headquarters = await apiClient.get('/api/v1/headquarters');

      // Guardar la lista de sedes en el almacenamiento
      await headquarterStorage.saveHeadquarters(json.encode(headquarters));

      return headquarters;
    } catch (e) {
      throw Exception('Error al obtener las sedes: $e');
    }
  }

  // Obtiene una sede específica por su ID.
  // FIXED: La respuesta del apiClient ya viene decodificada, no necesita json.decode()
  Future<Map<String, dynamic>> getHeadquarterByHeadquarterId(String headquarterId) async {
    try {
      // La respuesta ya viene decodificada del apiClient como Map<String, dynamic>
      final response = await apiClient.get('/api/v1/headquarters/$headquarterId');
      
      // Verificar que la respuesta sea un Map
      Map<String, dynamic> headquarter;
      
      if (response is Map<String, dynamic>) {
        headquarter = response;
      } else if (response is String) {
        // Solo si por alguna razón viene como String, decodificarlo
        headquarter = json.decode(response) as Map<String, dynamic>;
      } else {
        throw Exception('Formato de respuesta inesperado: ${response.runtimeType}');
      }

      // Guardar la sede específica en el almacenamiento
      await headquarterStorage.saveHeadquarter(headquarterId, json.encode(headquarter));

      return headquarter;
    } catch (e) {
      throw Exception('Error al obtener la sede: $e');
    }
  }
}