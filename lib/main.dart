import 'package:flutter/material.dart';
import 'pages/entries_page.dart';
import 'styles/app_styles.dart';

// Solo para escritorio
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // Inicializar SQLite para desktop (windows/mac/linux)
  if (!Platform.isAndroid && !Platform.isIOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Diario de Salud',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppStyles.mint),
        useMaterial3: true,
        scaffoldBackgroundColor: AppStyles.bg,
        primaryColor: AppStyles.mint,
      ),
      home: const EntriesPage(),
    );
  }
}
