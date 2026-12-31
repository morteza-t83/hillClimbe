import 'package:flutter/material.dart';

import '../game/driving_screen.dart';

class HillClimbeApp extends StatelessWidget {
  const HillClimbeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hill Climbe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
      ),
      home: const DrivingScreen(),
    );
  }
}
