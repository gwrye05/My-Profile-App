import 'package:flutter/material.dart';
import 'app_scaffold.dart';

class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: title,
      body: Center(child: Text('$title: coming soon')),
    );
  }
}