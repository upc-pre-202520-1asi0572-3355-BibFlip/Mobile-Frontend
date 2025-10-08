// Exceptions que usa la aplicación

class ServerException implements Exception {
  final String message;
  final int statusCode;

  ServerException({
    required this.message,
    this.statusCode = 500,
  });

  @override
  String toString() => 'ServerException: $message (Status Code: $statusCode)';
}

class UnauthorizedException implements Exception {
  final String message;

  UnauthorizedException({
    this.message = 'No autorizado. Por favor inicia sesión nuevamente.',
  });

  @override
  String toString() => 'UnauthorizedException: $message';
}

class NetworkException implements Exception {
  final String message;

  NetworkException({
    this.message = 'Error de conexión. Verifica tu conexión a internet.',
  });

  @override
  String toString() => 'NetworkException: $message';
}

class InvalidDataException implements Exception {
  final String message;

  InvalidDataException({
    this.message = 'Datos inválidos.',
  });

  @override
  String toString() => 'InvalidDataException: $message';
}

class CacheException implements Exception {
  final String message;

  CacheException({
    this.message = 'Error al acceder al almacenamiento local.',
  });

  @override
  String toString() => 'CacheException: $message';
}