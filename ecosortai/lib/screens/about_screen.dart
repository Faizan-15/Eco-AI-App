import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("About EcoSort AI")),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              "EcoSort AI",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            SizedBox(height: 20),

            Text(
              "EcoSort AI is an AI-powered mobile "
              "application developed using Flutter "
              "for waste classification and disposal guidance.",
            ),

            SizedBox(height: 20),

            Text("Developer: Muhammad Faizan Ashraf"),
          ],
        ),
      ),
    );
  }
}
