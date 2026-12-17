import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'shared/app_colors.dart';
import 'shared/theme_cubit.dart';
import 'features/login/view/login_page.dart';
import 'features/login/view/signup_page.dart';
import 'features/roadmap/cubit/roadmaps_cubit.dart';
import 'features/roadmap/data/roadmap_repository.dart';
import 'features/roadmap/view/main_page.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // If a user is already signed in, open the home screen directly.
    final bool isLoggedIn = FirebaseAuth.instance.currentUser != null;

    // Provide the cubits once, above all screens.
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => RoadmapsCubit(RoadmapRepository())),
        BlocProvider(create: (context) => ThemeCubit()),
      ],
      // Rebuild the app when dark mode is turned on or off.
      child: BlocBuilder<ThemeCubit, bool>(
        builder: (context, isDark) {
          return MaterialApp(
            title: 'PathFinder',
            debugShowCheckedModeBanner: false,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            theme: ThemeData(
              colorSchemeSeed: AppColors.primary,
              scaffoldBackgroundColor: AppColors.background,
              cardTheme: const CardThemeData(color: Colors.white),
              appBarTheme: const AppBarTheme(
                backgroundColor: AppColors.background,
                elevation: 0,
              ),
            ),
            darkTheme: ThemeData(
              colorSchemeSeed: AppColors.primary,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: AppColors.darkBackground,
              cardTheme: const CardThemeData(color: AppColors.darkCard),
              appBarTheme: const AppBarTheme(
                backgroundColor: AppColors.darkBackground,
                elevation: 0,
              ),
            ),
            initialRoute: isLoggedIn ? '/home' : '/login',
            routes: {
              '/login': (context) => const LoginPage(),
              '/signup': (context) => const SignupPage(),
              '/home': (context) => const MainPage(),
            },
          );
        },
      ),
    );
  }
}
