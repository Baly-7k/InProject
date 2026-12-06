
import 'dart:io';

/// Resultado de la validación de una fotografía.
class FaceAuthResult {
  final bool success;
  final String message;

  const FaceAuthResult({
    required this.success,
    required this.message,
  });
}

/// Servicio encargado de comprobar que la fotografía
/// capturada existe y contiene información válida.
class FaceAuthService {
  Future<FaceAuthResult> verificarCalidad(File image) async {
    try {
      if (!await image.exists()) {
        return const FaceAuthResult(
          success: false,
          message: 'La fotografía no existe. Inténtalo nuevamente.',
        );
      }

      final int fileSize = await image.length();

      if (fileSize == 0) {
        return const FaceAuthResult(
          success: false,
          message: 'La fotografía está vacía. Toma otra fotografía.',
        );
      }

      return const FaceAuthResult(
        success: true,
        message: 'Fotografía capturada correctamente.',
      );
    } catch (e) {
      return const FaceAuthResult(
        success: false,
        message: 'No se pudo verificar la fotografía.',
      );
    }
  }

  void dispose() {
    // No hay recursos que liberar actualmente.
  }
}
