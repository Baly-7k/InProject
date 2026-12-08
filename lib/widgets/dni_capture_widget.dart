
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/dni_data.dart';
import '../services/dni_ocr_service.dart';

class DniCaptureWidget extends StatefulWidget {
  final String label;

  // Valores admitidos: anverso, reverso y pasaporte.
  final String tipo;

  final File? initial;
  final ValueChanged<File> onChanged;
  final ValueChanged<DniData?>? onDniDetected;

  const DniCaptureWidget({
    super.key,
    required this.label,
    required this.tipo,
    required this.onChanged,
    this.initial,
    this.onDniDetected,
  });

  @override
  State<DniCaptureWidget> createState() => _DniCaptureWidgetState();
}

class _DniCaptureWidgetState extends State<DniCaptureWidget> {
  File? _image;
  bool _processing = false;
  DniData? _data;
  String _error = '';

  final DniOcrService _ocr = DniOcrService();
  final ImagePicker _picker = ImagePicker();

  bool get _esAnverso => widget.tipo == 'anverso';

  bool get _esPasaporte => widget.tipo == 'pasaporte';

  @override
  void initState() {
    super.initState();
    _image = widget.initial;
  }

  @override
  void didUpdateWidget(covariant DniCaptureWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initial?.path != widget.initial?.path) {
      _image = widget.initial;
    }
  }

  Future<void> _capturar(ImageSource source) async {
    if (_processing) return;

    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1600,
      );

      if (photo == null || !mounted) return;

      final File image = File(photo.path);

      setState(() {
        _image = image;
        _processing = _esAnverso;
        _error = '';
        _data = null;
      });

      widget.onChanged(image);
      widget.onDniDetected?.call(null);

      if (_esAnverso) {
        final DniData? data = await _ocr.procesarAnverso(image);

        if (!mounted) return;

        setState(() {
          _data = data;
          _processing = false;
        });

        widget.onDniDetected?.call(data);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _processing = false;
        _error = 'No se pudo procesar la imagen. '
            'Intenta nuevamente.';
      });
    }
  }

  void _mostrarOpciones() {
    if (_processing) return;

    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Tomar fotografía'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _capturar(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Elegir de galería'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _capturar(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _ocr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),

        const SizedBox(height: 8),

        GestureDetector(
          onTap: _mostrarOpciones,
          child: Container(
            height: 190,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              border: Border.all(
                color: Colors.grey.shade400,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: _processing
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 10),
                        Text('Analizando documento...'),
                      ],
                    ),
                  )
                : _image != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          _image!,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) {
                            return const Center(
                              child: Icon(
                                Icons.broken_image,
                                size: 55,
                              ),
                            );
                          },
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _esPasaporte
                                ? Icons.menu_book
                                : Icons.add_a_photo,
                            size: 48,
                            color: Colors.blueGrey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            child: Text(
                              'Coloca el documento sobre una superficie '
                              'plana, con buena luz y sin reflejos.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
          ),
        ),

        const SizedBox(height: 8),

        if (_image != null && !_processing)
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 18,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Documento seleccionado',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _mostrarOpciones,
                icon: const Icon(Icons.refresh),
                label: const Text('Cambiar'),
              ),
            ],
          ),

        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        if (_data != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Card(
              color: _data!.isValid
                  ? Colors.green[50]
                  : Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _data!.isValid
                          ? 'DNI detectado correctamente'
                          : 'No se detectaron todos los datos',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _data!.isValid
                            ? Colors.green[800]
                            : Colors.orange[800],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('DNI: ${_data!.numeroDni}'),
                    Text('Nombres: ${_data!.nombres}'),
                    Text(
                      'Apellidos: ${_data!.apellidoPaterno} '
                      '${_data!.apellidoMaterno}',
                    ),
                    if (_data!.fechaNacimiento != null)
                      Text(
                        'Nacimiento: '
                        '${_data!.fechaNacimiento!.day}/'
                        '${_data!.fechaNacimiento!.month}/'
                        '${_data!.fechaNacimiento!.year}',
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
