import 'package:flutter/material.dart';

import 'design/catalog.dart';
import 'design/theme.dart';

void main() => runApp(const InProjectDesignApp());

class InProjectDesignApp extends StatelessWidget {
  const InProjectDesignApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'InProject · Diseño',
    debugShowCheckedModeBanner: false,
    theme: InProjectTheme.light,
    home: const DesignCatalog(),
  );
}
