import 'package:flutter/material.dart';

class ScanningScreen extends StatelessWidget {
  const ScanningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan Waste")),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_alt, size: 100, color: Colors.green),

            SizedBox(height: 20),

            Text(
              "Camera Integration Coming Soon",
              style: TextStyle(fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}
