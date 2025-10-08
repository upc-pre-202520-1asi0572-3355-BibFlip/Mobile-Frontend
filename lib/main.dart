import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:bibflip_mobile_app/core/constants/api_client.dart';
import 'package:bibflip_mobile_app/features/data/repositories/auth_repository.dart';
import 'package:bibflip_mobile_app/features/presentation/auth/bloc/auth_bloc.dart';
import 'package:bibflip_mobile_app/features/presentation/auth/bloc/auth_event.dart';
import 'package:bibflip_mobile_app/core/routes/router.dart';
import 'package:bibflip_mobile_app/features/services/secure_storage.dart';
import 'package:bibflip_mobile_app/features/services/booking_notifications_service.dart'; // ✅ Import del servicio

Future<void> main() async {
  // Asegura la inicialización de los bindings antes de usar servicios asíncronos
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar el servicio de notificaciones
  await BookingNotificationService().initializeNotifications();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Configuración de dependencias
    final secureStorage = SecureStorage(
      storage: const FlutterSecureStorage(),
    );
    
    final apiClient = ApiClient(
      httpClient: http.Client(),
      secureStorage: secureStorage,
      baseUrl: 'https://bibflip-api-platform.azurewebsites.net', // Reemplaza con tu URL base
    );
    
    final authRepository = AuthRepository(
      apiClient: apiClient,
      secureStorage: secureStorage,
    );
    
    final authBloc = AuthBloc(
      authRepository: authRepository,
    )..add(AuthCheckRequested());
    
    final appRouter = AppRouter(authBloc: authBloc);

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
      ],
      child: MaterialApp.router(
        title: 'BibFlip Mobile',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        debugShowCheckedModeBanner: false,
        routerConfig: appRouter.router,
      ),
    );
  }
}
