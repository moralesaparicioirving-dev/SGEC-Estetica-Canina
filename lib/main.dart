import 'package:estetica_canina_m/presentation/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tu_proyecto/presentation/screens/worker_home_screen.dart';

void main() {
  // ProviderScope es vital: permite que Riverpod gestione la memoria de la app
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Estética Canina SGEC',
      debugShowCheckedModeBanner: false, // Quitamos la etiqueta "Debug" de la esquina
      theme: ThemeData(
        // Aquí definimos el "look & feel" de tu marca
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00695C)), // Un verde azulado profesional
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(), // Usamos la fuente Poppins (moderna y limpia)
      ),
      // Esta será la primera pantalla que vean al abrir la app
      home: const WorkerHomeScreen(),
    );
  }
}