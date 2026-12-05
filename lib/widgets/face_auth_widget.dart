
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/face_auth_service.dart';

class FaceAuthWidget extends StatefulWidget {
  final File dniAnverso;
  final ValueChanged<File?> onFaceCaptured;

  const FaceAuthWidget({
    super.key,
    required this.dniAnverso,
    required this.onFaceCaptured,
  });

  @override
  State<FaceAuthWidget> createState() => _FaceAuthWidgetState();
}

class _FaceAuthWidgetState extends State<FaceAuthWidget> {
  final ImagePicker _picker = ImagePicker();

  final FaceAuthService _service = FaceAuthService();

  File? _selfie;

  bool _processing = false;

  String _msg = '';

  bool? _success;

  // ------------------------------------------------------------
  // CAPTURAR FOTOGRAFÍA
  // ------------------------------------------------------------

  Future<void> _capturar() async {
    if (_processing) return;

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (photo == null || !mounted) return;

      final File image = File(photo.path);

      setState(() {
        _selfie = image;
        _processing = true;
        _msg = 'Verificando calidad de la fotografía...';
        _success = null;
      });

      final result = await _service.verificarCalidad(image);

      if (!mounted) return;

      setState(() {
        _processing = false;
        _msg = result.message;
        _success = result.success;

        if (!result.success) {
          _selfie = null;
        }
      });

      if (result.success) {
        widget.onFaceCaptured(image);
      } else {
        widget.onFaceCaptured(null);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _processing = false;
        _selfie = null;
        _success = false;
        _msg =
            'No se pudo realizar la autenticación facial. '
            'Inténtalo nuevamente.';
      });

      widget.onFaceCaptured(null);
    }
  }

  // ------------------------------------------------------------
  // ELIMINAR FOTOGRAFÍA
  // ------------------------------------------------------------

  void _eliminarSelfie() {
    if (_processing) return;

    setState(() {
      _selfie = null;
      _msg = '';
      _success = null;
    });

    widget.onFaceCaptured(null);
  }

  // ------------------------------------------------------------
  // LIBERAR RECURSOS
  // ------------------------------------------------------------

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // INTERFAZ
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // INSTRUCCIONES
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '📸 Instrucciones para la autenticación facial',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),

              SizedBox(height: 8),

              Text(
                '• Ubícate en un lugar bien iluminado.',
              ),

              Text(
                '• No uses gorra, lentes oscuros ni mascarilla.',
              ),

              Text(
                '• Mira de frente a la cámara.',
              ),

              Text(
                '• Mantén el rostro centrado.',
              ),

              Text(
                '• Mantén una expresión natural.',
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // ÁREA DE LA FOTOGRAFÍA
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 240,
            ),
            child: AspectRatio(
              aspectRatio: 220 / 280,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(120),
                  border: Border.all(
                    color: const Color(0xFFF5A623),
                    width: 3,
                  ),
                  color: Colors.grey[200],
                ),

                child: _selfie != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(120),

                        child: Image.file(
                          _selfie!,
                          fit: BoxFit.cover,

                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return const Icon(
                              Icons.broken_image,
                              size: 70,
                              color: Colors.grey,
                            );
                          },
                        ),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.face,
                            size: 80,
                            color: Colors.grey,
                          ),

                          SizedBox(height: 8),

                          Text(
                            'Centra tu rostro aquí',
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),

        // BOTÓN DE CAPTURA
        SizedBox(
          width: double.infinity,
          height: 55,

          child: ElevatedButton.icon(
            onPressed: _processing ? null : _capturar,

            icon: Icon(
              _processing
                  ? Icons.hourglass_top
                  : Icons.camera_front,
            ),

            label: Text(
              _processing
                  ? 'Verificando...'
                  : _selfie != null
                      ? 'Volver a tomar fotografía'
                      : 'Realizar autenticación facial',
            ),

            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D1B2A),
              foregroundColor: Colors.white,

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),

        // BOTÓN PARA ELIMINAR
        if (_selfie != null && !_processing)
          TextButton.icon(
            onPressed: _eliminarSelfie,

            icon: const Icon(
              Icons.delete_outline,
            ),

            label: const Text(
              'Eliminar fotografía',
            ),
          ),

        // INDICADOR DE PROCESAMIENTO
        if (_processing)
          const Padding(
            padding: EdgeInsets.only(top: 12),

            child: LinearProgressIndicator(),
          ),

        // MENSAJES DE RESULTADO
        if (_msg.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),

            child: Text(
              _msg,

              textAlign: TextAlign.center,

              style: TextStyle(
                color: _success == true
                    ? Colors.green[700]
                    : _success == false
                        ? Colors.red[700]
                        : Colors.blueGrey,

                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
