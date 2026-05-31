import 'package:flutter/material.dart';
import 'login_page.dart';
import 'dashboard_page.dart';
import 'home_page.dart';
import 'seller_page.dart';
import 'admin_page.dart';
import 'landing.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lawliet Empire',
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'ShareTechMono',
        scaffoldBackgroundColor: const Color(0xFF0A0010),
        colorScheme: const ColorScheme.dark().copyWith(
          primary: const Color(0xFFFF007A),        // Neon Purple
          secondary: const Color(0xFFFF007A),       // Neon Pink
          tertiary: const Color(0xFFFF44AA),        // Lighter Neon Pink
          surface: const Color(0xFF1A0030),         // Dark Purple Surface
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: Colors.white,
          error: const Color(0xFFFF007A),           // Neon Pink for errors
          onError: Colors.white,
          outline: const Color(0xFFFF007A),         // Neon Purple outline
          surfaceContainerHighest: const Color(0xFF1A0030),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0A0010),
          foregroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFFFF007A)),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontFamily: 'ShareTechMono',
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A0030),
          shadowColor: Color(0x4DFF007A),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(
              color: Color(0x4DFF007A),
              width: 1,
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF007A),
            foregroundColor: Colors.white,
            shadowColor: Color(0x80FF007A),
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFFF007A),
            side: const BorderSide(color: Color(0xFFFF007A)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFFFF007A),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFFFF007A),
          foregroundColor: Colors.white,
          splashColor: Color(0xFFFF007A),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1A0030),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: Color(0x66FF007A),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: Color(0x4DFF007A),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: Color(0xFFFF007A),
              width: 2,
            ),
          ),
          hintStyle: const TextStyle(color: Color(0x66FFFFFF)),
          labelStyle: const TextStyle(color: Color(0xFFFF007A)),
          prefixIconColor: const Color(0xFFFF007A),
          suffixIconColor: const Color(0xFFFF007A),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFFF007A);
            }
            return Colors.grey.shade600;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0x66FF007A);
            }
            return Colors.grey.shade800;
          }),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFFF007A);
            }
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(Colors.white),
          side: const BorderSide(color: Color(0x99FF007A)),
        ),
        radioTheme: RadioThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFFF007A);
            }
            return Colors.grey.shade600;
          }),
        ),
        tabBarTheme: TabBarThemeData(
          labelColor: const Color(0xFFFF007A),
          unselectedLabelColor: const Color(0x80FFFFFF),
          indicatorColor: const Color(0xFFFF007A),
          indicator: const UnderlineTabIndicator(
            borderSide: BorderSide(color: Color(0xFFFF007A), width: 2),
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF0A0010),
          selectedItemColor: Color(0xFFFF007A),
          unselectedItemColor: Color(0xFF6B6B80),
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFF1A0030),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(
              color: Color(0x66FF007A),
            ),
          ),
          titleTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          contentTextStyle: const TextStyle(
            color: Color(0xD9FFFFFF),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF1A0030),
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFFF007A)),
          ),
          actionTextColor: const Color(0xFFFF007A),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0x33FF007A),
          thickness: 1,
        ),
        iconTheme: const IconThemeData(color: Color(0xFFFF007A)),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Color(0xFFFF007A),
          linearTrackColor: Color(0xFF1A0030),
          circularTrackColor: Color(0xFF1A0030),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: Color(0xFFFF007A),
          inactiveTrackColor: Color(0xFF1A0030),
          thumbColor: Color(0xFFFF007A),
          overlayColor: Color(0x33FF007A),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF1A0030),
          selectedColor: const Color(0xFFFF007A),
          labelStyle: const TextStyle(color: Colors.white),
          side: const BorderSide(color: Color(0x66FF007A)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          tileColor: Color(0xFF1A0030),
          iconColor: Color(0xFFFF007A),
          textColor: Colors.white,
          selectedColor: Color(0xFFFF007A),
          selectedTileColor: Color(0x26FF007A),
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: Color(0xFFFF007A),
          selectionColor: Color(0x44FF007A),
          selectionHandleColor: Color(0xFFFF007A),
        ),
        highlightColor: const Color(0x1AFF007A),
        splashColor: const Color(0x26FF007A),
        focusColor: const Color(0x33FF007A),
        hoverColor: const Color(0x1AFF007A),
      ),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(builder: (_) => LandingPage());
          case '/login':
            return MaterialPageRoute(builder: (_) => const LoginPage());
          case '/dashboard':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => DashboardPage(
                username: args['username'],
                password: args['password'],
                role: args['role'],
                sessionKey: args['key'],
                expiredDate: args['expiredDate'],
                listBug: List<Map<String, dynamic>>.from(args['listBug'] ?? []),
                listBugGroup: List<Map<String, dynamic>>.from(args['listBugGroup'] ?? []),
                listDoos: List<Map<String, dynamic>>.from(args['listDoos'] ?? []),
                news: List<Map<String, dynamic>>.from(args['news'] ?? []),
              ),
            );

          case '/home':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => HomePage(
                username: args['username'],
                password: args['password'],
                listBug: List<Map<String, dynamic>>.from(args['listBug'] ?? []),
                role: args['role'],
                expiredDate: args['expiredDate'],
                sessionKey: args['sessionKey'],
              ),
            );

          case '/seller':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => SellerPage(
                keyToken: args['keyToken'],
              ),
            );

          case '/admin':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => AdminPage(
                sessionKey: args['sessionKey'],
                userRole: args['userRole'] ?? 'member',
              ),
            );

          default:
            return MaterialPageRoute(
              builder: (_) => const Scaffold(
                body: Center(child: Text("404 - Not Found")),
              ),
            );
        }
      },
    );
  }
}
