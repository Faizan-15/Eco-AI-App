import 'package:flutter/material.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("History")),
      body: ListView(
        children: const [
          ListTile(
            leading: Icon(Icons.recycling),
            title: Text("Plastic Bottle"),
            subtitle: Text("Previously Scanned"),
          ),

          ListTile(
            leading: Icon(Icons.recycling),
            title: Text("Paper Box"),
            subtitle: Text("Previously Scanned"),
          ),
        ],
      ),
    );
  }
}
