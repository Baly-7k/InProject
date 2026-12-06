import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/dni_data.dart';

class DniOcrService {
  final TextRecognizer _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  /// Procesa la imagen del DNI (anverso) y extrae los datos.
  Future<DniData?> procesarAnverso(File imagen) async {
    try {
      final inputImage = InputImage.fromFile(imagen);
      final recognized = await _recognizer.processImage(inputImage);
      final texto = recognized.text.toUpperCase();

      // Extraer DNI (8 dígitos consecutivos)
      final dniMatch = RegExp(r'\b\d{8}\b').firstMatch(texto);
      final numeroDni = dniMatch?.group(0) ?? '';

      // Extraer nombres (línea después de "NOMBRES" o similar)
      final nombres = _extraerCampo(texto, ['NOMBRES', 'NOMBRE']);
      final apPaterno = _extraerCampo(texto, ['APELLIDO PATERNO', 'PRIMER APELLIDO']);
      final apMaterno = _extraerCampo(texto, ['APELLIDO MATERNO', 'SEGUNDO APELLIDO']);

      // Extraer fecha de nacimiento (formato DD/MM/YYYY o DD-MM-YYYY)
      final fechaMatch = RegExp(r'\b(\d{2})[/-](\d{2})[/-](\d{4})\b').firstMatch(texto);
      DateTime? fechaNac;
      if (fechaMatch != null) {
        try {
          fechaNac = DateTime(
            int.parse(fechaMatch.group(3)!),
            int.parse(fechaMatch.group(2)!),
            int.parse(fechaMatch.group(1)!),
          );
        } catch (_) {}
      }

      return DniData(
        numeroDni: numeroDni,
        nombres: nombres,
        apellidoPaterno: apPaterno,
        apellidoMaterno: apMaterno,
        fechaNacimiento: fechaNac,
      );
    } catch (e) {
      return null;
    }
  }

  String _extraerCampo(String texto, List<String> claves) {
    for (final clave in claves) {
      final idx = texto.indexOf(clave);
      if (idx != -1) {
        final resto = texto.substring(idx + clave.length).trim();
        final linea = resto.split('\n').first.trim();
        final limpio = linea.replaceAll(RegExp(r'[^A-ZÁÉÍÓÚÑ ]'), '').trim();
        if (limpio.length >= 2) return limpio;
      }
    }
    return '';
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}