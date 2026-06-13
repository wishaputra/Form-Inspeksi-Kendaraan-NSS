import 'package:flutter/material.dart';
import 'inspection_form.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Leasing',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: InspectionForm(),
    );
  }
}
