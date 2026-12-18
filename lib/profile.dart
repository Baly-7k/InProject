
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.clientLayout = false});

  final bool clientLayout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _personalSection = GlobalKey();
  final _documentsSection = GlobalKey();
  final _securitySection = GlobalKey();
  final _companySection = GlobalKey();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  final _nombreController = TextEditingController();
  final _apellidoPaternoController = TextEditingController();
  final _apellidoMaternoController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _passwordController = TextEditingController();

  final _rucController = TextEditingController();
  final _razonSocialController = TextEditingController();
  final _nombreComercialController = TextEditingController();
  final _direccionFiscalController = TextEditingController();
  final _representanteLegalController = TextEditingController();

  String _email = '';
  String _tipoDocumento = 'dni';
  String _numeroDocumento = '';
  String _selectedCountryCode = '+51';

  DateTime? _fechaNacimiento;

  // Modalidades independientes.
  Set<String> _roles = {};
  List<String> _especialidadesCliente = [];
  List<String> _puestosProveedor = [];

  // Documentos y archivos: ahora se guardan como URLs de Storage.
  String? _imagenUrl;
  String? _dniAnversoUrl;
  String? _dniReversoUrl;
  String? _pasaporteUrl;
  String? _antecedentesUrl;
  String? _selfieUrl;

  File? _newImage;
  File? _newDniAnv;
  File? _newDniRev;
  File? _newPasaporte;
  File? _newAntecedentes;
  File? _newSelfie;

  Map<String, dynamic> _documentosActuales = {};
  Map<String, dynamic> _empresaActual = {};
  Map<String, dynamic> _clienteActual = {};
  Map<String, dynamic> _proveedorActual = {};

  bool _isLoading = true;
  bool _isSaving = false;
  bool _tieneTelefono = false;
  bool _tieneGoogle = false;

  final List<String> _allowedCountryCodes = ['+51', '+1'];

  final List<String> _categorias = [
    'Albañilería y obra gruesa',
    'Acabados y revestimientos',
    'Instalaciones eléctricas',
    'Instalaciones sanitarias',
    'Carpintería y metalmecánica',
  ];

  final Map<String, List<String>> _puestosPorCategoria = {
    'Albañilería y obra gruesa': [
      'Albañil',
      'Fierrero',
      'Encofrador',
      'Concretista',
      'Tarrajero',
    ],
    'Acabados y revestimientos': [
      'Pintor',
      'Drywallero',
      'Empapelador',
      'Yesero',
      'Ceramista',
    ],
    'Instalaciones eléctricas': [
      'Electricista',
      'Técnico en redes',
      'Instalador de alarmas',
      'Electricista industrial',
      'Técnico en iluminación',
    ],
    'Instalaciones sanitarias': [
      'Gasfitero',
      'Instalador de desagüe',
      'Técnico en calefacción',
      'Plomero',
      'Instalador de grifería',
    ],
    'Carpintería y metalmecánica': [
      'Carpintero',
      'Soldador',
      'Herrero',
      'Vidriero',
      'Estructurero',
    ],
  };

  bool get _esCliente => _roles.contains('cliente');
  bool get _esProveedor => _roles.contains('proveedor');

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoPaternoController.dispose();
    _apellidoMaternoController.dispose();
    _telefonoController.dispose();
    _passwordController.dispose();
    _rucController.dispose();
    _razonSocialController.dispose();
    _nombreComercialController.dispose();
    _direccionFiscalController.dispose();
    _representanteLegalController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      if (!doc.exists) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final data = doc.data() ?? {};

      final rolesGuardados = List<String>.from(data['roles'] ?? []);

      // Compatibilidad con los registros antiguos que solo tenían "rol".
      if (rolesGuardados.isNotEmpty) {
        _roles = rolesGuardados.toSet();
      } else {
        final rolAntiguo = data['rol'];
        if (rolAntiguo == 1) {
          _roles = {'cliente'};
        } else if (rolAntiguo == 2) {
          _roles = {'proveedor'};
        }
      }

      _clienteActual = Map<String, dynamic>.from(
        data['cliente'] ?? {},
      );

      _proveedorActual = Map<String, dynamic>.from(
        data['proveedor'] ?? {},
      );

      _empresaActual = Map<String, dynamic>.from(
        data['empresa'] ?? {},
      );

      // Migración de especialidades del esquema anterior.
      final especialidadesAntiguas =
          List<String>.from(data['especialidades'] ?? []);

      _especialidadesCliente = List<String>.from(
        _clienteActual['especialidades'] ??
            (_roles.contains('cliente') && !_roles.contains('proveedor')
                ? especialidadesAntiguas
                : []),
      );

      _puestosProveedor = List<String>.from(
        _proveedorActual['puestosContratacion'] ??
            (_roles.contains('proveedor') && !_roles.contains('cliente')
                ? especialidadesAntiguas
                : []),
      );

      final empresaAnidada =
          Map<String, dynamic>.from(_proveedorActual['empresa'] ?? {});

      if (_empresaActual.isEmpty) {
        _empresaActual = empresaAnidada;
      }

      _documentosActuales = Map<String, dynamic>.from(
        data['documentos'] ?? {},
      );

      _nombreController.text = data['nombre'] ?? '';
      _apellidoPaternoController.text = data['apellidoPaterno'] ?? '';
      _apellidoMaternoController.text = data['apellidoMaterno'] ?? '';

      _tipoDocumento = data['tipoDocumento'] ?? 'dni';
      _numeroDocumento =
          data['numeroDocumento'] ?? data['dni'] ?? '';

      _telefonoController.text = data['telefono'] ?? '';

      final telefono = _telefonoController.text;
      if (telefono.startsWith('+51')) {
        _selectedCountryCode = '+51';
        _telefonoController.text = telefono.substring(3);
      } else if (telefono.startsWith('+1')) {
        _selectedCountryCode = '+1';
        _telefonoController.text = telefono.substring(2);
      }

      _email = data['email'] ?? user.email ?? '';

      if (data['fechaNacimiento'] is Timestamp) {
        _fechaNacimiento =
            (data['fechaNacimiento'] as Timestamp).toDate();
      }

      _imagenUrl = data['imagen'];
      _dniAnversoUrl = _documentosActuales['dni_anverso'];
      _dniReversoUrl = _documentosActuales['dni_reverso'];
      _pasaporteUrl = _documentosActuales['pasaporte'];
      _antecedentesUrl = _documentosActuales['antecedentes'];
      _selfieUrl = _documentosActuales['selfie_facial'];

      _rucController.text = _empresaActual['ruc'] ?? '';
      _razonSocialController.text =
          _empresaActual['razonSocial'] ?? '';
      _nombreComercialController.text =
          _empresaActual['nombreComercial'] ?? '';
      _direccionFiscalController.text =
          _empresaActual['direccionFiscal'] ?? '';
      _representanteLegalController.text =
          _empresaActual['representanteLegal'] ?? '';

      _tieneTelefono =
          user.providerData.any((p) => p.providerId == 'phone');
      _tieneGoogle =
          user.providerData.any((p) => p.providerId == 'google.com');
    } catch (e) {
      _showMessage('Error al cargar el perfil: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _changePassword() async {
    final password = _passwordController.text.trim();

    if (password.length < 6) {
      _showMessage('La contraseña debe tener al menos 6 caracteres');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _auth.currentUser!.updatePassword(password);
      _passwordController.clear();
      _showMessage('Contraseña actualizada');
    } on FirebaseAuthException catch (e) {
      _showMessage('Error al cambiar contraseña: ${e.message}');
    } catch (e) {
      _showMessage('Error al cambiar contraseña: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickImage(String type, ImageSource source) async {
    FocusScope.of(context).unfocus();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lost_photo_type', type);

    try {
      final photo = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1200,
      );

      if (photo == null) return;

      setState(() {
        final file = File(photo.path);

        switch (type) {
          case 'perfil':
            _newImage = file;
            break;
          case 'dni_anverso':
            _newDniAnv = file;
            break;
          case 'dni_reverso':
            _newDniRev = file;
            break;
          case 'pasaporte':
            _newPasaporte = file;
            break;
          case 'antecedentes':
            _newAntecedentes = file;
            break;
          case 'selfie_facial':
            _newSelfie = file;
            break;
        }
      });
    } finally {
      await prefs.remove('lost_photo_type');
    }
  }

  void _showImageSourceOptions(String type) {
    FocusScope.of(context).unfocus();

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Tomar foto con cámara'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(type, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Elegir de galería'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(type, ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _uploadFile(
    File? file,
    String folder,
    String fileName,
  ) async {
    if (file == null) return null;

    final user = _auth.currentUser;
    if (user == null) throw Exception('Usuario no autenticado');

    final reference = _storage
        .ref()
        .child('users/${user.uid}/$folder/$fileName');

    final extension = file.path.split('.').last.toLowerCase();

    await reference.putFile(
      file,
      SettableMetadata(
        contentType: extension == 'png'
            ? 'image/png'
            : extension == 'pdf'
                ? 'application/pdf'
                : 'image/jpeg',
      ),
    );

    return await reference.getDownloadURL();
  }

  Future<void> _saveProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (_roles.isEmpty) {
      _showMessage('Debes tener al menos una modalidad activa');
      return;
    }

    if (_esCliente && _especialidadesCliente.isEmpty) {
      _showMessage('Selecciona al menos un puesto que sabes realizar');
      return;
    }

    if (_esProveedor) {
      if (_puestosProveedor.isEmpty) {
        _showMessage('Selecciona al menos un puesto que necesitas contratar');
        return;
      }

      if (_rucController.text.trim().isEmpty ||
          _razonSocialController.text.trim().isEmpty) {
        _showMessage('El RUC y la razón social son obligatorios para proveedores');
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      // Subir archivos nuevos a Storage.
      final imagenUrl = await _uploadFile(
            _newImage,
            'images',
            'profile.jpg',
          ) ??
          _imagenUrl;

      final dniAnversoUrl = await _uploadFile(
            _newDniAnv,
            'documents',
            'dni_anverso.jpg',
          ) ??
          _dniAnversoUrl;

      final dniReversoUrl = await _uploadFile(
            _newDniRev,
            'documents',
            'dni_reverso.jpg',
          ) ??
          _dniReversoUrl;

      final pasaporteUrl = await _uploadFile(
            _newPasaporte,
            'documents',
            'pasaporte.jpg',
          ) ??
          _pasaporteUrl;

      final antecedentesUrl = await _uploadFile(
            _newAntecedentes,
            'documents',
            'antecedentes.jpg',
          ) ??
          _antecedentesUrl;

      final selfieUrl = await _uploadFile(
            _newSelfie,
            'documents',
            'selfie_facial.jpg',
          ) ??
          _selfieUrl;

      // Mantener solo los documentos que corresponden al tipo elegido.
      final documentos = <String, dynamic>{
        'antecedentes': antecedentesUrl,
        'selfie_facial': selfieUrl,
      };

      if (_tipoDocumento == 'dni') {
        documentos['dni_anverso'] = dniAnversoUrl;
        documentos['dni_reverso'] = dniReversoUrl;
      } else {
        documentos['pasaporte'] = pasaporteUrl;
      }

      final empresa = {
        'ruc': _rucController.text.trim(),
        'razonSocial': _razonSocialController.text.trim(),
        'nombreComercial': _nombreComercialController.text.trim(),
        'direccionFiscal': _direccionFiscalController.text.trim(),
        'representanteLegal': _representanteLegalController.text.trim(),
      };

      final cliente = Map<String, dynamic>.from(_clienteActual);
      final proveedor = Map<String, dynamic>.from(_proveedorActual);

      if (_esCliente) {
        cliente['especialidades'] = _especialidadesCliente;
      }

      if (_esProveedor) {
        proveedor['puestosContratacion'] = _puestosProveedor;
        proveedor['empresa'] = empresa;
      }

      final roles = _roles.toList();

      // Compatibilidad con pantallas antiguas que consultan "rol".
      final int rolPrincipal = _esCliente ? 1 : 2;
      final String rolNombre = _esCliente && _esProveedor
          ? 'Ambos'
          : _esCliente
              ? 'Cliente'
              : 'Proveedor';

      final Map<String, dynamic> updateData = {
        'nombre': _nombreController.text.trim(),
        'apellidoPaterno': _apellidoPaternoController.text.trim(),
        'apellidoMaterno': _apellidoMaternoController.text.trim(),
        'telefono':
            '$_selectedCountryCode${_telefonoController.text.trim()}',
        'fechaNacimiento': _fechaNacimiento != null
            ? Timestamp.fromDate(_fechaNacimiento!)
            : null,
        'tipoDocumento': _tipoDocumento,
        'numeroDocumento': _numeroDocumento,
        'roles': roles,
        'rol': rolPrincipal,
        'rolNombre': rolNombre,
        'imagen': imagenUrl,
        'documentos': documentos,
      };

      // No borrar los datos de una modalidad que no se está editando.
      if (_esCliente) {
        updateData['cliente'] = cliente;
      }

      if (_esProveedor) {
        updateData['proveedor'] = proveedor;
        updateData['empresa'] = empresa;
      }

      // Compatibilidad temporal con el campo antiguo.
      // Cuando solo existe una modalidad, se conserva el formato anterior.
      if (_esCliente && !_esProveedor) {
        updateData['especialidades'] = _especialidadesCliente;
      } else if (_esProveedor && !_esCliente) {
        updateData['especialidades'] = _puestosProveedor;
      }

      await _firestore
          .collection('users')
          .doc(user.uid)
          .update(updateData);

      _imagenUrl = imagenUrl;
      _dniAnversoUrl = dniAnversoUrl;
      _dniReversoUrl = dniReversoUrl;
      _pasaporteUrl = pasaporteUrl;
      _antecedentesUrl = antecedentesUrl;
      _selfieUrl = selfieUrl;

      _newImage = null;
      _newDniAnv = null;
      _newDniRev = null;
      _newPasaporte = null;
      _newAntecedentes = null;
      _newSelfie = null;

      _showMessage('Perfil actualizado exitosamente');

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Error al guardar el perfil: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editarPuestos({required bool cliente}) async {
    final seleccionados = Set<String>.from(
      cliente ? _especialidadesCliente : _puestosProveedor,
    );

    String selectedCat = _categorias.first;
    final limite = cliente ? 5 : 20;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final puestosDisponibles =
                _puestosPorCategoria[selectedCat] ?? [];

            return AlertDialog(
              title: Text(
                cliente
                    ? 'Puestos que sabes realizar'
                    : 'Puestos que necesitas contratar',
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 430,
                child: Column(
                  children: [
                    Text(
                      'Seleccionados: ${seleccionados.length}/$limite',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCat,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Categoría',
                        border: OutlineInputBorder(),
                      ),
                      items: _categorias
                          .map(
                            (categoria) => DropdownMenuItem(
                              value: categoria,
                              child: Text(
                                categoria,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedCat = value);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView(
                        children: puestosDisponibles.map((puesto) {
                          return CheckboxListTile(
                            dense: true,
                            title: Text(puesto),
                            value: seleccionados.contains(puesto),
                            onChanged: (value) {
                              setDialogState(() {
                                if (value == true) {
                                  if (seleccionados.length < limite) {
                                    seleccionados.add(puesto);
                                  } else {
                                    _showMessage(
                                      'El máximo permitido es $limite puestos',
                                    );
                                  }
                                } else {
                                  seleccionados.remove(puesto);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      if (cliente) {
                        _especialidadesCliente =
                            seleccionados.toList();
                      } else {
                        _puestosProveedor = seleccionados.toList();
                      }
                    });
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Guardar selección'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _vincularGoogle() async {
    try {
      await GoogleSignIn.instance.initialize();

      final googleUser =
          await GoogleSignIn.instance.authenticate();

      final googleAuth = await googleUser.authentication;

      const scopes = <String>['email'];

      final authorization =
          await googleUser.authorizationClient.authorizeScopes(scopes);

      final credential = GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.currentUser?.linkWithCredential(credential);

      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .update({'email': googleUser.email});

      if (mounted) {
        setState(() {
          _tieneGoogle = true;
          _email = googleUser.email;
        });
      }

      _showMessage('Google vinculado con éxito');
    } catch (e) {
      _showMessage('Error al vincular Google: $e');
    }
  }

  Future<void> _vincularTelefono() async {
    if (_telefonoController.text.trim().isEmpty) {
      _showMessage('Ingresa un número de teléfono');
      return;
    }

    final cleanPhone = _telefonoController.text.replaceAll(
      RegExp(r'[^\d]'),
      '',
    );

    final phoneNumber = '$_selectedCountryCode$cleanPhone';

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (credential) async {
          try {
            await _auth.currentUser?.linkWithCredential(credential);
            if (mounted) setState(() => _tieneTelefono = true);
            _showMessage('Teléfono vinculado con éxito');
          } catch (e) {
            _showMessage('No se pudo vincular el teléfono: $e');
          }
        },
        verificationFailed: (e) {
          _showMessage('Error: ${e.message}');
        },
        codeSent: (verificationId, resendToken) {
          final codeController = TextEditingController();

          showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Código SMS'),
              content: TextField(
                controller: codeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Código de verificación',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final code = codeController.text.trim();

                    if (code.isEmpty) return;

                    Navigator.pop(dialogContext);

                    try {
                      final credential =
                          PhoneAuthProvider.credential(
                        verificationId: verificationId,
                        smsCode: code,
                      );

                      await _auth.currentUser
                          ?.linkWithCredential(credential);

                      if (mounted) {
                        setState(() => _tieneTelefono = true);
                      }

                      _showMessage('Teléfono vinculado con éxito');
                    } catch (e) {
                      _showMessage('Código incorrecto o inválido');
                    } finally {
                      codeController.dispose();
                    }
                  },
                  child: const Text('Verificar'),
                ),
              ],
            ),
          );
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (e) {
      _showMessage('Error al enviar SMS: $e');
    }
  }

  Widget _buildImagePreview({
    required File? file,
    required String? url,
    required String label,
    required String type,
  }) {
    ImageProvider? image;

    if (file != null) {
      image = FileImage(file);
    } else if (url != null && url.isNotEmpty) {
      image = NetworkImage(url);
    }

    return Column(
      children: [
        GestureDetector(
          onTap: () => _showImageSourceOptions(type),
          child: Container(
            height: 95,
            width: 95,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey),
              image: image != null
                  ? DecorationImage(
                      image: image,
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: image == null
                ? const Icon(Icons.add_a_photo, size: 35)
                : null,
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          width: 100,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mis modalidades',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Puedes trabajar como cliente, proveedor o utilizar ambas modalidades.',
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Cliente'),
          subtitle: const Text(
            'Selecciona los puestos que sabes realizar (máximo 5).',
          ),
          value: _esCliente,
          onChanged: (value) {
            setState(() {
              if (value == true) {
                _roles.add('cliente');
              } else {
                _roles.remove('cliente');
              }
            });
          },
        ),
        if (_esCliente) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Puestos que sabes realizar',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            _editarPuestos(cliente: true),
                        icon: const Icon(Icons.edit, color: Colors.blue),
                      ),
                    ],
                  ),
                  Text(
                    '${_especialidadesCliente.length}/5 seleccionados',
                  ),
                  const SizedBox(height: 8),
                  if (_especialidadesCliente.isEmpty)
                    const Text('Todavía no has seleccionado puestos.')
                  else
                    Wrap(
                      spacing: 6,
                      children: _especialidadesCliente
                          .map((e) => Chip(label: Text(e)))
                          .toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
        const Divider(),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Proveedor'),
          subtitle: const Text(
            'Selecciona los puestos que necesitas contratar (máximo 20).',
          ),
          value: _esProveedor,
          onChanged: (value) {
            setState(() {
              if (value == true) {
                _roles.add('proveedor');
              } else {
                _roles.remove('proveedor');
              }
            });
          },
        ),
        if (_esProveedor) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Puestos que necesitas contratar',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            _editarPuestos(cliente: false),
                        icon: const Icon(Icons.edit, color: Colors.blue),
                      ),
                    ],
                  ),
                  Text('${_puestosProveedor.length}/20 seleccionados'),
                  const SizedBox(height: 8),
                  if (_puestosProveedor.isEmpty)
                    const Text('Todavía no has seleccionado puestos.')
                  else
                    Wrap(
                      spacing: 6,
                      children: _puestosProveedor
                          .map((e) => Chip(label: Text(e)))
                          .toList(),
                    ),
                  const Divider(height: 25),
                  Text(
                    'Datos de empresa',
                    key: _companySection,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    _rucController,
                    'RUC',
                    keyboardType: TextInputType.number,
                  ),
                  _textField(_razonSocialController, 'Razón social'),
                  _textField(
                    _nombreComercialController,
                    'Nombre comercial',
                  ),
                  _textField(
                    _direccionFiscalController,
                    'Dirección fiscal',
                  ),
                  _textField(
                    _representanteLegalController,
                    'Representante legal',
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildIdentificationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Documento de identificación',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Text(
          'Tipo de documento: ${_tipoDocumento.toUpperCase()}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: TextEditingController(text: _numeroDocumento),
          readOnly: true,
          decoration: const InputDecoration(
            labelText: 'Número de documento',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        if (_tipoDocumento == 'dni') ...[
          const Text(
            'Documentos del DNI',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildImagePreview(
                file: _newDniAnv,
                url: _dniAnversoUrl,
                label: 'DNI anverso',
                type: 'dni_anverso',
              ),
              _buildImagePreview(
                file: _newDniRev,
                url: _dniReversoUrl,
                label: 'DNI reverso',
                type: 'dni_reverso',
              ),
            ],
          ),
        ] else ...[
          const Text(
            'Documento de pasaporte',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Center(
            child: _buildImagePreview(
              file: _newPasaporte,
              url: _pasaporteUrl,
              label: 'Pasaporte',
              type: 'pasaporte',
            ),
          ),
        ],
        const SizedBox(height: 15),
        const Text(
          'Documentos adicionales',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceAround,
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildImagePreview(
              file: _newAntecedentes,
              url: _antecedentesUrl,
              label: 'Antecedentes',
              type: 'antecedentes',
            ),
            _buildImagePreview(
              file: _newSelfie,
              url: _selfieUrl,
              label: 'Selfie facial',
              type: 'selfie_facial',
            ),
          ],
        ),
      ],
    );
  }

  Widget _sectionLink(String label, GlobalKey target) => OutlinedButton(
    onPressed: () {
      final section = target.currentContext;
      if (section != null) {
        Scrollable.ensureVisible(section, duration: const Duration(milliseconds: 260));
      }
    },
    child: Text(label),
  );

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    ImageProvider? profileImage;

    if (_newImage != null) {
      profileImage = FileImage(_newImage!);
    } else if (_imagenUrl != null && _imagenUrl!.isNotEmpty) {
      profileImage = NetworkImage(_imagenUrl!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.clientLayout) ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _sectionLink('Personal', _personalSection),
                  _sectionLink('Documentos', _documentsSection),
                  if (_esProveedor) _sectionLink('Empresa', _companySection),
                  _sectionLink('Contraseña', _securitySection),
                ],
              ),
              const SizedBox(height: 20),
            ],
            Center(
              child: GestureDetector(
                onTap: () => _showImageSourceOptions('perfil'),
                child: CircleAvatar(
                  radius: 60,
                  backgroundImage: profileImage,
                  backgroundColor: Colors.grey[300],
                  child: profileImage == null
                      ? const Icon(Icons.camera_alt, size: 40)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 25),

            Text(
              'Información personal',
              key: _personalSection,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _textField(_nombreController, 'Nombre'),
            _textField(_apellidoPaternoController, 'Apellido paterno'),
            _textField(_apellidoMaternoController, 'Apellido materno'),

            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _fechaNacimiento == null
                    ? 'Fecha de nacimiento'
                    : '${_fechaNacimiento!.day}/${_fechaNacimiento!.month}/${_fechaNacimiento!.year}',
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _fechaNacimiento ?? DateTime(2000),
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );

                if (picked != null) {
                  setState(() => _fechaNacimiento = picked);
                }
              },
            ),

            const SizedBox(height: 10),
            Row(
              children: [
                DropdownButton<String>(
                  value: _selectedCountryCode,
                  items: _allowedCountryCodes
                      .map(
                        (code) => DropdownMenuItem(
                          value: code,
                          child: Text(code),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCountryCode = value);
                    }
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _telefonoController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            TextField(
              controller: TextEditingController(text: _email),
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                border: OutlineInputBorder(),
                filled: true,
              ),
            ),

            if (!_tieneTelefono || !_tieneGoogle) ...[
              const SizedBox(height: 20),
              const Text(
                'Vincular cuentas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (!_tieneGoogle)
                ElevatedButton.icon(
                  onPressed: _vincularGoogle,
                  icon: const Icon(Icons.g_mobiledata, size: 30),
                  label: const Text('Vincular con Google'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              if (!_tieneTelefono)
                ElevatedButton.icon(
                  onPressed: _vincularTelefono,
                  icon: const Icon(Icons.phone),
                  label: const Text('Vincular número de teléfono'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
            ],

            const SizedBox(height: 25),
            KeyedSubtree(key: _documentsSection, child: _buildIdentificationSection()),

            const SizedBox(height: 25),
            _buildRoleSection(),

            const SizedBox(height: 25),
            Text(
              'Cambiar contraseña',
              key: _securitySection,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Nueva contraseña',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _isSaving ? null : _changePassword,
              child: const Text('Actualizar contraseña'),
            ),

            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveProfile,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D1B2A),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 55),
              ),
              child: _isSaving
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text('Guardar cambios de perfil'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
