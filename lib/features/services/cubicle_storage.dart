
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CubicleStorage {
  final FlutterSecureStorage storage;
  CubicleStorage({required this.storage});

  // Guardar todas los cubiculos
  Future<void> saveCubicles(String cubiclesJson) async {
    await storage.write(key: 'cubicles', value: cubiclesJson);
  }

  // Obtener todas los cubiculos
  Future<String?> getCubicles() async {
    return await storage.read(key: 'cubicles');
  }

  // Guardar un cubiculo
  Future<void> saveCubicle(String cubicleId, String cubicleJson) async {
    await storage.write(key: 'cubicle_$cubicleId', value: cubicleJson);
  }

  // Obtener un cubiculo por su ID
  Future<String?> getCubicle(String cubicleId) async {
    return await storage.read(key: 'cubicle_$cubicleId');
  }


}