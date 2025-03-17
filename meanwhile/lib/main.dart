import 'package:flutter/material.dart';

void main() {
  runApp(const MeanwhileApp());
}

class MeanwhileApp extends StatelessWidget {
  const MeanwhileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meanwhile',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // You can customize your theme here to match your SwiftUI app
        // For example:
        // brightness: Brightness.light, // or dark
        // primaryColor: Colors.yourColor,
      ),
      home: const ContentView(),
    );
  }
}

class ContentView extends StatefulWidget {
  const ContentView({super.key});

  @override
  State<ContentView> createState() => _ContentViewState();
}

class _ContentViewState extends State<ContentView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: const [
            // Your main content will go here
          ],
        ),
      ),
    );
  }
} 