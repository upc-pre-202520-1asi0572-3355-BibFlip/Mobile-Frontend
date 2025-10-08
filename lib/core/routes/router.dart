import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:bibflip_mobile_app/core/navigation/bottom_navigation.dart';
import 'package:bibflip_mobile_app/features/presentation/auth/bloc/auth_bloc.dart';
import 'package:bibflip_mobile_app/features/presentation/auth/bloc/auth_state.dart';
import 'package:bibflip_mobile_app/features/presentation/auth/screens/login_screen.dart';
import 'package:bibflip_mobile_app/features/presentation/auth/screens/register_screen.dart';
import 'package:bibflip_mobile_app/features/presentation/headquarters/screens/search-headquarters_screen.dart';

import '../constants/api_client.dart';
import '../../features/data/repositories/headquarter_repository.dart';
import '../../features/presentation/headquarters/screens/detail-headquarter_screen.dart';
import '../../features/presentation/home/screens/home_screen.dart';
import '../../features/services/headquarter_storage.dart';
import '../../features/services/secure_storage.dart';
import 'package:http/http.dart' as http;

class AppRouter {
  final AuthBloc authBloc;

  AppRouter({required this.authBloc});

  late final router = GoRouter(
    debugLogDiagnostics: true,
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(authBloc.stream),
    redirect: (context, state) {
      final isAuthenticated = authBloc.state is Authenticated;
      final isAuthRoute = state.matchedLocation == '/login' || 
                         state.matchedLocation == '/register';

      if (!isAuthenticated && !isAuthRoute) {
        return '/login';
      }

      if (isAuthenticated && isAuthRoute) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (_, __) => '/home',
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      
      ShellRoute(
        builder: (context, state, child) {
          return ScaffoldWithBottomNavigation(
            currentRoute: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
              path: '/headquarters',
              builder: (context, state) => SearchHeadquartersScreen(
                  repository: HeadquarterRepository(
                      apiClient: ApiClient(
                        httpClient: http.Client(),
                        secureStorage: SecureStorage(storage: const FlutterSecureStorage()),
                        baseUrl: 'https://bibflip-api-platform.azurewebsites.net',
                      ),
                      headquarterStorage: HeadquarterStorage(
                          storage: const FlutterSecureStorage()
                      )
                  )
              )
          ),
          GoRoute(
            path: '/headquarters/:headquarterId',
            builder: (context, state) {
              final headquarterIdStr = state.pathParameters['headquarterId'];
              
              // Validar que el ID no sea nulo y sea un número válido
              if (headquarterIdStr == null) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Error')),
                  body: const Center(
                    child: Text('ID de sede no proporcionado'),
                  ),
                );
              }

              final headquarterId = int.tryParse(headquarterIdStr);
              
              if (headquarterId == null) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Error')),
                  body: const Center(
                    child: Text('ID de sede inválido'),
                  ),
                );
              }

              return DetailHeadquarterScreen(
                headquarterId: headquarterId,
                repository: HeadquarterRepository(
                    apiClient: ApiClient(
                      httpClient: http.Client(),
                      secureStorage: SecureStorage(storage: const FlutterSecureStorage()),
                      baseUrl: 'https://bibflip-api-platform.azurewebsites.net',
                    ),
                    headquarterStorage: HeadquarterStorage(
                        storage: const FlutterSecureStorage()
                    )
                ),
              );
            },
          ),
        ],
      ),
    ],
  );

}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (dynamic _) => notifyListeners(),
        );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}