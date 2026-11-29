import 'package:flutter/material.dart';

import 'design/guide.dart';
import 'design/theme.dart';

void main() => runApp(const InProjectDesignApp());

class InProjectDesignApp extends StatelessWidget {
  const InProjectDesignApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'InProject · Guía visual',
    debugShowCheckedModeBanner: false,
    theme: InProjectTheme.light,
    home: const DesignGuide(),
  );
}
