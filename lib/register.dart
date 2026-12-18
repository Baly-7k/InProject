
import 'dart:io';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import 'main.dart';
import 'models/dni_data.dart';
import 'widgets/dni_capture_widget.dart';
import 'widgets/face_auth_widget.dart';
import 'widgets/custom_dashboard.dart';

class RegisterScreen extends StatefulWidget {
  final User? existingUser;

  const RegisterScreen({
    super.key,
    this.existingUser,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with WidgetsBindingObserver {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  static const int _maxFileBytes = 10 * 1024 * 1024;
  final _picker = ImagePicker();
  final _pageController = PageController();
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  int _currentPage = 0;
  bool _isSaving = false;
  bool _isAuthenticating = false;
  bool _restoring = true;

  // Datos personales
  final _nombreController = TextEditingController();
  final _apellidoPaternoController = TextEditingController();
  final _apellidoMaternoController = TextEditingController();
  final _dniController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _phoneAuthController = TextEditingController();
  final _emailController = TextEditingController();

  // Contraseña: solo memoria temporal. Nunca se persiste.
  final _passController = TextEditingController();
  final _confirmPassController = TextEditingController();
  bool _obscurePass = true;
  double _passStrength = 0;
  String _passMessage = '';
  Color _passColor = Colors.grey;
  List<bool> _passRules = List.filled(5, false);

  // Empresa
  final _rucController = TextEditingController();
  final _razonSocialController = TextEditingController();
  final _nombreComercialController = TextEditingController();
  final _direccionFiscalController = TextEditingController();
  final _representanteLegalController = TextEditingController();

  // Especialidades
  final _searchProfesionController = TextEditingController();
  String _searchPuesto = '';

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

  String _selectedCategoria = 'Albañilería y obra gruesa';
  List<String> _puestosSeleccionados = [];

  // Autenticación
  String _emailGoogle = '';
  String _selectedCountryCode = '+51';
  final List<String> _allowedCountryCodes = ['+51', '+1', '+52'];

  bool _isGoogleLinked = false;
  bool _isPhoneLinked = false;
  String _phoneFlowMode = 'login';

  // Documento
  String _tipoDocumento = 'dni';
  DateTime? _fechaNacimiento;
  String? _rolSeleccionado;

  // Fotografías persistentes
  File? _fotoPerfil;
  File? _dniAnverso;
  File? _dniReverso;
  File? _docAntecedentes;
  File? _selfieFacial;

  DniData? _dniData;

  // El progreso y los archivos temporales pertenecen a una sola cuenta.
  // Nunca se comparte el mismo espacio entre UID diferentes.
  String get _registrationPrefix {
    final uid = _auth.currentUser?.uid ?? widget.existingUser?.uid;
    if (uid != null) return 'registration_$uid';

    // Antes de crear el UID de Firebase, el correo identifica el borrador.
    // Una vez autenticado, todo se traslada al espacio definitivo del UID.
    final email = _emailController.text.trim().toLowerCase();
    if (email.isNotEmpty) {
      return 'registration_email_${Uri.encodeComponent(email)}';
    }
    return 'registration_anonymous';
  }

  String _registrationKey(String key) => '${_registrationPrefix}_$key';

  String get _registrationFolderName {
    final uid = _auth.currentUser?.uid ?? widget.existingUser?.uid;
    if (uid != null) return 'inproject_registration_$uid';
    final email = _emailController.text.trim().toLowerCase();
    if (email.isNotEmpty) return 'inproject_registration_email_${Uri.encodeComponent(email)}';
    return 'inproject_registration_anonymous';
  }

  // ------------------------------------------------------------
  // PÁGINAS
  // ------------------------------------------------------------

  List<Widget> _paginas() {
    return [
      _buildAuthPage(),
      _buildLinkAuthPage(),
      _buildPersonalDataPage(),
      _buildPasswordPage(),
      _buildRolesPage(),
      _buildDocumentPage(),
      _buildFacialPage(),
      _buildProfilePage(),
      _rolSeleccionado == 'proveedor'
          ? _buildBuscoAPage()
          : _buildEspecialidadesPage(),
      if (_rolSeleccionado == 'proveedor') _buildEmpresaPage(),
    ];
  }

  int get _totalPages => _paginas().length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final user = widget.existingUser ?? _auth.currentUser;

    if (user != null) {
      _prefillData(user);
    }

    _restoreProgress();
  }

  void _prefillData(User user) {
    if (user.email != null) {
      _emailGoogle = user.email!;
      _emailController.text = user.email!;
      _isGoogleLinked = user.providerData.any(
        (provider) => provider.providerId == 'google.com',
      );
    }

    if (user.phoneNumber != null) {
      _telefonoController.text =
          user.phoneNumber!.replaceFirst(_selectedCountryCode, '');
      _isPhoneLinked = true;
    }
  }

  // ------------------------------------------------------------
  // PERSISTENCIA DE FOTOGRAFÍAS
  // ------------------------------------------------------------

  Future<Directory> _getPhotoDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final directory = Directory('${base.path}/$_registrationFolderName');

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<File?> _persistPhoto(File? source, String name) async {
    if (source == null || !await source.exists()) return null;

    final directory = await _getPhotoDirectory();
    final destination = File('${directory.path}/$name.jpg');

    await source.copy(destination.path);
    return destination;
  }

  Future<File?> _restorePhoto(String name) async {
    final directory = await _getPhotoDirectory();
    final file = File('${directory.path}/$name.jpg');

    if (await file.exists()) return file;
    return null;
  }

  Future<void> _savePhoto(String type, File file) async {
    final saved = await _persistPhoto(file, type);
    if (!mounted || saved == null) return;

    setState(() {
      switch (type) {
        case 'perfil':
          _fotoPerfil = saved;
          break;
        case 'dni_anverso':
          _dniAnverso = saved;
          break;
        case 'dni_reverso':
          _dniReverso = saved;
          break;
        case 'antecedentes':
          _docAntecedentes = saved;
          break;
        case 'selfie':
          _selfieFacial = saved;
          break;
      }
    });

    await _saveProgress();
  }

  // ------------------------------------------------------------
  // GUARDAR Y RESTAURAR PROGRESO
  // ------------------------------------------------------------

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final signedInUser = _auth.currentUser ?? widget.existingUser;
    if (signedInUser == null && _emailController.text.trim().isNotEmpty) {
      await prefs.setString('registration_active_email', _emailController.text.trim().toLowerCase());
    } else if (signedInUser != null) {
      await prefs.remove('registration_active_email');
    }

    await prefs.setInt(_registrationKey('page'), _currentPage);
    await prefs.setString(_registrationKey('nombre'), _nombreController.text);
    await prefs.setString(_registrationKey('ap_pat'), _apellidoPaternoController.text);
    await prefs.setString(_registrationKey('ap_mat'), _apellidoMaternoController.text);
    await prefs.setString(_registrationKey('documento'), _dniController.text);
    await prefs.setString(_registrationKey('tipo_documento'), _tipoDocumento);
    await prefs.setString(_registrationKey('tel'), _telefonoController.text);
    await prefs.setString(_registrationKey('email'), _emailGoogle);
    await prefs.setString(_registrationKey('email_user'), _emailController.text.trim());
    // Contraseña y confirmación solo en almacenamiento cifrado del dispositivo.
    await _secureStorage.write(key: _registrationKey('password'), value: _passController.text);
    await _secureStorage.write(key: _registrationKey('confirm_password'), value: _confirmPassController.text);
    await prefs.setString(_registrationKey('rol'), _rolSeleccionado ?? '');
    await prefs.setString(_registrationKey('country'), _selectedCountryCode);

    await prefs.setBool(_registrationKey('google'), _isGoogleLinked);
    await prefs.setBool(_registrationKey('phone'), _isPhoneLinked);
    await prefs.setString(
      _registrationKey('fecha'),
      _fechaNacimiento?.toIso8601String() ?? '',
    );

    await prefs.setStringList(_registrationKey('puestos'), _puestosSeleccionados);
    await prefs.setString(_registrationKey('categoria'), _selectedCategoria);
    await prefs.setString(_registrationKey('ruc'), _rucController.text);
    await prefs.setString(_registrationKey('razon'), _razonSocialController.text);
    await prefs.setString(_registrationKey('comercial'), _nombreComercialController.text);
    await prefs.setString(_registrationKey('direccion'), _direccionFiscalController.text);
    await prefs.setString(_registrationKey('representante'), _representanteLegalController.text);

    // Solo se guardan rutas locales. Los bytes nunca se guardan en preferencias.
    await prefs.setString(_registrationKey('foto_perfil'), _fotoPerfil?.path ?? '');
    await prefs.setString(_registrationKey('dni_anverso'), _dniAnverso?.path ?? '');
    await prefs.setString(_registrationKey('dni_reverso'), _dniReverso?.path ?? '');
    await prefs.setString(_registrationKey('antecedentes'), _docAntecedentes?.path ?? '');
    await prefs.setString(_registrationKey('selfie'), _selfieFacial?.path ?? '');
  }

  Future<void> _restoreProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    final authAtRestore = _auth.currentUser ?? widget.existingUser;
    if (authAtRestore == null) {
      _emailController.text = prefs.getString('registration_active_email') ?? '';
    }

    _nombreController.text = prefs.getString(_registrationKey('nombre')) ?? '';
    _apellidoPaternoController.text = prefs.getString(_registrationKey('ap_pat')) ?? '';
    _apellidoMaternoController.text = prefs.getString(_registrationKey('ap_mat')) ?? '';
    _dniController.text = prefs.getString(_registrationKey('documento')) ?? '';
    _tipoDocumento = prefs.getString(_registrationKey('tipo_documento')) ?? 'dni';
    if (_tipoDocumento != 'dni' && _tipoDocumento != 'pasaporte') {
      _tipoDocumento = 'dni';
    }

    if (_telefonoController.text.isEmpty) {
      _telefonoController.text = prefs.getString(_registrationKey('tel')) ?? '';
    }
    _emailGoogle = prefs.getString(_registrationKey('email')) ?? '';
    _emailController.text = prefs.getString(_registrationKey('email_user')) ?? _emailGoogle;
    _passController.text = await _secureStorage.read(key: _registrationKey('password')) ?? '';
    _confirmPassController.text = await _secureStorage.read(key: _registrationKey('confirm_password')) ?? '';
    _checkPasswordStrength(_passController.text);
    _rolSeleccionado = _emptyToNull(prefs.getString(_registrationKey('rol')));
    _selectedCountryCode = prefs.getString(_registrationKey('country')) ?? '+51';
    if (!_allowedCountryCodes.contains(_selectedCountryCode)) {
      _selectedCountryCode = '+51';
    }

    final authUser = _auth.currentUser ?? widget.existingUser;
    if (authUser != null) {
      _isGoogleLinked = authUser.providerData.any((p) => p.providerId == 'google.com');
      _isPhoneLinked = authUser.phoneNumber != null ||
          authUser.providerData.any((p) => p.providerId == 'phone');
      if (_emailController.text.isEmpty && authUser.email != null) {
        _emailController.text = authUser.email!;
      }
    } else {
      _isGoogleLinked = prefs.getBool(_registrationKey('google')) ?? false;
      _isPhoneLinked = prefs.getBool(_registrationKey('phone')) ?? false;
    }

    final fecha = prefs.getString(_registrationKey('fecha')) ?? '';
    _fechaNacimiento = fecha.isEmpty ? null : DateTime.tryParse(fecha);
    _puestosSeleccionados = prefs.getStringList(_registrationKey('puestos')) ?? [];
    _selectedCategoria = prefs.getString(_registrationKey('categoria')) ?? _categorias.first;
    if (!_categorias.contains(_selectedCategoria)) _selectedCategoria = _categorias.first;

    _rucController.text = prefs.getString(_registrationKey('ruc')) ?? '';
    _razonSocialController.text = prefs.getString(_registrationKey('razon')) ?? '';
    _nombreComercialController.text = prefs.getString(_registrationKey('comercial')) ?? '';
    _direccionFiscalController.text = prefs.getString(_registrationKey('direccion')) ?? '';
    _representanteLegalController.text = prefs.getString(_registrationKey('representante')) ?? '';

    _fotoPerfil = await _restorePhoto('perfil');
    _dniAnverso = await _restorePhoto('dni_anverso');
    _dniReverso = await _restorePhoto('dni_reverso');
    _docAntecedentes = await _restorePhoto('antecedentes');
    _selfieFacial = await _restorePhoto('selfie');

    final savedPage = prefs.getInt(_registrationKey('page')) ?? 0;
    final user = _auth.currentUser ?? widget.existingUser;
    _currentPage = user != null && savedPage == 0 ? 1 : savedPage;
    _currentPage = _currentPage.clamp(0, _totalPages - 1);

    if (mounted) {
      setState(() => _restoring = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_currentPage);
        }
      });
    }
    await _recoverLostPhoto(prefs);
  }

  String? _emptyToNull(String? value) {
    if (value == null || value.isEmpty) return null;
    return value;
  }

  Future<void> _recoverLostPhoto(SharedPreferences prefs) async {
    try {
      final response = await _picker.retrieveLostData();

      if (response.isEmpty) {
        await prefs.remove(_registrationKey('lost_photo_type'));
        return;
      }

      final lostType = prefs.getString(_registrationKey('lost_photo_type'));

      if (lostType == null) return;

      final files = <XFile>[];

      if (response.file != null) {
        files.add(response.file!);
      }

      files.addAll(response.files ?? []);

      if (files.isEmpty) return;

      final saved = await _persistPhoto(
        File(files.first.path),
        lostType,
      );

      if (saved == null || !mounted) return;

      setState(() {
        switch (lostType) {
          case 'perfil':
            _fotoPerfil = saved;
            break;
          case 'dni_anverso':
            _dniAnverso = saved;
            break;
          case 'dni_reverso':
            _dniReverso = saved;
            break;
          case 'antecedentes':
            _docAntecedentes = saved;
            break;
          case 'selfie':
            _selfieFacial = saved;
            break;
        }
      });

      await prefs.remove(_registrationKey('lost_photo_type'));
      await _saveProgress();
    } catch (e) {
      debugPrint('Error recuperando fotografía: $e');
    }
  }

  // ------------------------------------------------------------
  // CAPTURA DE FOTOGRAFÍAS
  // ------------------------------------------------------------

  Future<void> _takePhoto(String type, ImageSource source) async {
    FocusScope.of(context).unfocus();

    final prefs = await SharedPreferences.getInstance();

    await _saveProgress();
    await prefs.setString(_registrationKey('lost_photo_type'), type);

    try {
      final photo = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (photo == null || !mounted) {
        await prefs.remove(_registrationKey('lost_photo_type'));
        return;
      }

      await _savePhoto(type, File(photo.path));
      await prefs.remove(_registrationKey('lost_photo_type'));
    } catch (e) {
      await prefs.remove(_registrationKey('lost_photo_type'));
      _showMessage('No se pudo seleccionar la fotografía: $e');
    }
  }

  // ------------------------------------------------------------
  // VALIDACIÓN DEL DOCUMENTO
  // ------------------------------------------------------------

  bool get _documentoValido {
    final numero = _dniController.text.trim();

    if (_tipoDocumento == 'dni') {
      return RegExp(r'^\d{8}$').hasMatch(numero);
    }

    return RegExp(r'^[A-Za-z0-9]{6,20}$').hasMatch(numero);
  }

  String get _nombreDocumento {
    return _tipoDocumento == 'dni' ? 'DNI' : 'Pasaporte';
  }

  Future<void> _continueWithEmail() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showMessage('Ingresa un correo electrónico válido.');
      return;
    }
    _emailGoogle = email;
    await _saveProgress();
    if (!mounted) return;
    setState(() => _currentPage = 1);
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.ease,
    );
  }

  Future<void> _createEmailAccountIfNeeded() async {
    if (_auth.currentUser != null || widget.existingUser != null) return;

    final email = _emailController.text.trim();
    final password = _passController.text;
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-created',
        message: 'Firebase no devolvió el usuario creado.',
      );
    }

    _emailGoogle = email;
    await _saveProgress();
  }

  // ------------------------------------------------------------
  // GOOGLE
  // ------------------------------------------------------------

  Future<void> _signInWithGoogle() async {
    if (_isAuthenticating) return;

    setState(() => _isAuthenticating = true);

    try {
      await GoogleSignIn.instance.initialize();

      final googleUser =
          await GoogleSignIn.instance.authenticate();

      final googleAuth = await googleUser.authentication;

      final authorization =
          await googleUser.authorizationClient.authorizeScopes(
        const ['email'],
      );

      final credential = GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      final user = result.user;

      if (user == null) {
        throw Exception('No se pudo autenticar al usuario.');
      }

      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();

      if (doc.exists && _validRoles(data?['roles'])) {
        await _redirectToDashboard(user);
        return;
      }

      _emailGoogle = user.email ?? '';
      _emailController.text = user.email ?? _emailController.text;
      _isGoogleLinked = true;

      if (user.displayName != null) {
        final names = user.displayName!.trim().split(RegExp(r'\s+'));

        if (names.isNotEmpty) {
          _nombreController.text = names.first;
        }

        if (names.length > 1) {
          _apellidoPaternoController.text = names.sublist(1).join(' ');
        }
      }

      _currentPage = 1;

      await _saveProgress();

      if (mounted) {
        setState(() {});
        _pageController.jumpToPage(1);
      }
    } on FirebaseAuthException catch (e) {
      _showMessage('Error de Google [${e.code}]: ${e.message}');
    } catch (e) {
      _showMessage('Error al iniciar con Google: $e');
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  Future<void> _vincularCuentaGoogle() async {
    if (_isAuthenticating) return;

    setState(() => _isAuthenticating = true);

    try {
      await GoogleSignIn.instance.initialize();

      final googleUser =
          await GoogleSignIn.instance.authenticate();

      final googleAuth = await googleUser.authentication;

      final authorization =
          await googleUser.authorizationClient.authorizeScopes(
        const ['email'],
      );

      final credential = GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
        idToken: googleAuth.idToken,
      );

      final user = _auth.currentUser;

      if (user == null) {
        _showMessage('Primero inicia sesión.');
        return;
      }

      await user.linkWithCredential(credential);

      _isGoogleLinked = true;
      _emailGoogle = googleUser.email;
      _emailController.text = googleUser.email;

      await _saveProgress();

      _showMessage('Cuenta de Google vinculada correctamente.');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'provider-already-linked') {
        _isGoogleLinked = true;
        await _saveProgress();
        _showMessage('Google ya estaba vinculado.');
      } else {
        _showMessage('Error Google [${e.code}]: ${e.message}');
      }
    } catch (e) {
      _showMessage('Error al vincular Google: $e');
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  // ------------------------------------------------------------
  // TELÉFONO
  // ------------------------------------------------------------

  Future<void> _sendPhoneCode({required String mode}) async {
    final input = _phoneAuthController.text.trim();
    final cleanPhone = input.replaceAll(RegExp(r'[^\d]'), '');

    if (cleanPhone.isEmpty) {
      _showMessage('Ingresa un número de teléfono.');
      return;
    }

    _phoneFlowMode = mode;

    setState(() => _isAuthenticating = true);

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: '$_selectedCountryCode$cleanPhone',
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          await _handlePhoneCredential(credential);
        },
        verificationFailed: (error) {
          if (!mounted) return;

          setState(() => _isAuthenticating = false);
          _showMessage(
            'Error SMS [${error.code}]: ${error.message}',
          );
        },
        codeSent: (verificationId, resendToken) {
          if (!mounted) return;

          setState(() => _isAuthenticating = false);
          _showSmsCodeDialog(verificationId);
        },
        codeAutoRetrievalTimeout: (verificationId) {},
      );
    } catch (e) {
      _showMessage('Error al enviar SMS: $e');

      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  void _showSmsCodeDialog(String verificationId) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Verificación telefónica'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Código SMS',
              hintText: '123456',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final code = controller.text.trim();

                if (code.length != 6) return;

                Navigator.pop(dialogContext);

                setState(() => _isAuthenticating = true);

                try {
                  final credential = PhoneAuthProvider.credential(
                    verificationId: verificationId,
                    smsCode: code,
                  );

                  await _handlePhoneCredential(credential);
                } catch (e) {
                  _showMessage('No se pudo verificar el código: $e');
                } finally {
                  if (mounted) {
                    setState(() => _isAuthenticating = false);
                  }
                }
              },
              child: const Text('Verificar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handlePhoneCredential(
    PhoneAuthCredential credential,
  ) async {
    try {
      if (_phoneFlowMode == 'link') {
        final user = _auth.currentUser;

        if (user == null) {
          _showMessage('No existe una sesión para vincular.');
          return;
        }

        final linked = await user.linkWithCredential(credential);
        await linked.user?.reload();
        final refreshedUser = _auth.currentUser ?? linked.user ?? user;
        _isPhoneLinked = refreshedUser.phoneNumber != null ||
            refreshedUser.providerData.any((p) => p.providerId == 'phone');
        _telefonoController.text = refreshedUser.phoneNumber ??
            '$_selectedCountryCode${_phoneAuthController.text.trim()}';

        if (mounted) {
          setState(() {
            _isPhoneLinked = true;
            if (_currentPage == 0) _currentPage = 1;
          });
          if (_pageController.hasClients && _pageController.page?.round() == 0) {
            _pageController.jumpToPage(1);
          }
        }
        await _saveProgress();
        _showMessage('Teléfono verificado y vinculado correctamente.');
      } else {
        final result = await _auth.signInWithCredential(credential);
        final user = result.user;

        if (user == null) return;

        final doc =
            await _firestore.collection('users').doc(user.uid).get();

        final roles = doc.data()?['roles'];

        if (doc.exists && _validRoles(roles)) {
          await _redirectToDashboard(user);
        } else {
          _isPhoneLinked = true;
          _telefonoController.text = user.phoneNumber ??
              '$_selectedCountryCode${_phoneAuthController.text.trim()}';
          _currentPage = 1;

          await _saveProgress();

          if (mounted) {
            setState(() {});
            _pageController.jumpToPage(1);
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'provider-already-linked') {
        final user = _auth.currentUser;
        _isPhoneLinked = user?.phoneNumber != null ||
            (user?.providerData.any((p) => p.providerId == 'phone') ?? false);
        if (mounted) setState(() {});
        await _saveProgress();
        _showMessage('Este teléfono ya está vinculado y verificado.');
      } else {
        _showMessage('Error telefónico [${e.code}]: ${e.message}');
      }
    } catch (e) {
      _showMessage('Error de autenticación: $e');
    }
  }

  // ------------------------------------------------------------
  // ROLES Y DASHBOARD
  // ------------------------------------------------------------

  bool _validRoles(dynamic roles) {
    return roles is List && roles.any((role) =>
        role == 'cliente' || role == 'proveedor' ||
        role == 1 || role == '1' || role == 2 || role == '2');
  }

  Future<void> _redirectToDashboard(User user) async {
    try {
      final doc =
          await _firestore.collection('users').doc(user.uid).get();

      if (!mounted) return;

      final data = doc.data();

      if (!doc.exists || data == null || !_validRoles(data['roles'])) {
        _showMessage('Tu perfil todavía no está completo.');
        return;
      }

      final rawRoles = data['roles'];
      final roles = rawRoles is List
          ? rawRoles.map((role) {
              if (role == 1 || role == '1') return 'cliente';
              if (role == 2 || role == '2') return 'proveedor';
              return role.toString();
            }).where((role) => role == 'cliente' || role == 'proveedor').toSet().toList()
          : <String>[];

      if (roles.isEmpty) {
        final legacyRole = data['rol'];
        if (legacyRole == 1 || legacyRole == '1') roles.add('cliente');
        if (legacyRole == 2 || legacyRole == '2') roles.add('proveedor');
      }

      if (roles.isEmpty) {
        _showMessage('El perfil no tiene un rol válido. Completa nuevamente tu registro.');
        return;
      }

      if (roles.length > 1) {
        _showRoleSelectionDialog(roles, data);
        return;
      }

      _openDashboardForRole(roles.first, roles, data);
    } catch (e) {
      _showMessage('No se pudo abrir el Dashboard: $e');
    }
  }

  void _showRoleSelectionDialog(
    List<String> roles,
    Map<String, dynamic> userData,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Selecciona tu modo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: roles.map((role) {
            return ListTile(
              title: Text(role.toUpperCase()),
              leading: Icon(
                role == 'cliente' ? Icons.person : Icons.work,
              ),
              onTap: () {
                Navigator.pop(dialogContext);
                _openDashboardForRole(role, [role], userData);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _openDashboardForRole(
    String initialRole,
    List<String> roles,
    Map<String, dynamic> userData,
  ) {
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => CustomDashboard(
          initialRole: initialRole,
          userRoles: roles,
          userData: userData,
        ),
      ),
      (route) => false,
    );
  }

  // ------------------------------------------------------------
  // CONTRASEÑA
  // ------------------------------------------------------------

  void _checkPasswordStrength(String value) {
    final rules = [
      value.length >= 8,
      RegExp(r'[A-Z]').hasMatch(value),
      RegExp(r'[a-z]').hasMatch(value),
      RegExp(r'[0-9]').hasMatch(value),
      RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(value),
    ];

    final passed = rules.where((rule) => rule).length;

    setState(() {
      _passRules = rules;
      _passStrength = passed / 5;

      if (value.isEmpty) {
        _passMessage = '';
        _passColor = Colors.grey;
      } else if (passed < 3) {
        _passMessage = 'Débil';
        _passColor = Colors.red;
      } else if (passed < 5) {
        _passMessage = 'Media';
        _passColor = Colors.orange;
      } else {
        _passMessage = 'Fuerte';
        _passColor = Colors.green;
      }
    });
  }

  bool get _passValida => _passRules.every((rule) => rule);

  // ------------------------------------------------------------
  // GUARDADO FINAL
  // ------------------------------------------------------------

  /// Sube cada archivo a Firebase Storage. Firestore solo recibe la URL,
  /// nunca los bytes ni una cadena Base64.
  Future<String> _uploadFileToStorage(
    File? file,
    String uid,
    String fileName, {
    String? previousUrl,
  }) async {
    final reference = _storage.ref().child('users/$uid/documents/$fileName');
    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      cacheControl: 'private,max-age=86400',
      customMetadata: {'uid': uid, 'originalName': fileName},
    );

    if (file != null && await file.exists()) {
      final size = await file.length();
      if (size >= _maxFileBytes) {
        throw StateError('$fileName supera el límite de 10 MB. Selecciona un archivo más pequeño.');
      }
      final snapshot = await reference.putFile(file, metadata);
      return await snapshot.ref.getDownloadURL();
    }

    // Compatibilidad y migración automática de registros antiguos que guardaban
    // imágenes Base64 en Firestore. Si ya es una URL, se conserva sin duplicar.
    final oldValue = (previousUrl ?? '').trim();
    if (oldValue.isEmpty) return '';
    if (oldValue.startsWith('https://') || oldValue.startsWith('http://')) {
      return oldValue;
    }

    try {
      final encoded = oldValue.startsWith('data:')
          ? oldValue.substring(oldValue.indexOf(',') + 1)
          : oldValue;
      final bytes = base64Decode(base64.normalize(encoded));
      if (bytes.length >= _maxFileBytes) {
        throw StateError('$fileName supera el límite de 10 MB.');
      }
      final snapshot = await reference.putData(bytes, metadata);
      return await snapshot.ref.getDownloadURL();
    } on FormatException {
      // No se copia una cadena que no sea URL ni Base64 válido a Firestore.
      throw StateError('El archivo antiguo $fileName no es una URL ni Base64 válido. Vuelve a cargarlo.');
    }
  }

  Future<User> _ensureEmailPasswordLinked(User initialUser) async {
    final email = _emailController.text.trim().isNotEmpty
        ? _emailController.text.trim()
        : (initialUser.email ?? '').trim();
    final password = _passController.text;

    if (email.isEmpty) {
      throw FirebaseAuthException(
        code: 'email-required',
        message: 'Ingresa un correo para habilitar el acceso con contraseña.',
      );
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      throw FirebaseAuthException(code: 'invalid-email', message: 'El correo no es válido.');
    }

    final credential = EmailAuthProvider.credential(email: email, password: password);
    await initialUser.reload();
    final refreshed = _auth.currentUser ?? initialUser;
    final hasPasswordProvider = refreshed.providerData.any(
      (provider) => provider.providerId == 'password',
    );

    if (hasPasswordProvider) {
      // No crea otra cuenta: comprueba que la contraseña ingresada corresponde
      // a la credencial ya vinculada a este mismo UID.
      await refreshed.reauthenticateWithCredential(credential);
      return _auth.currentUser ?? refreshed;
    }

    final linked = await refreshed.linkWithCredential(credential);
    await linked.user?.reload();
    return _auth.currentUser ?? linked.user ?? initialUser;
  }

  Future<void> _saveData() async {
    if (_isSaving) return;

    if (_auth.currentUser == null && widget.existingUser == null) {
      _validateAndJump(0, 'Debes autenticarte primero.');
      return;
    }

    if (_nombreController.text.trim().isEmpty ||
        _apellidoPaternoController.text.trim().isEmpty ||
        _dniController.text.trim().isEmpty ||
        _fechaNacimiento == null) {
      _validateAndJump(2, 'Completa tus datos personales.');
      return;
    }

    if (!_documentoValido) {
      _validateAndJump(
        2,
        _tipoDocumento == 'dni'
            ? 'El DNI debe contener exactamente 8 dígitos.'
            : 'El pasaporte debe contener entre 6 y 20 caracteres alfanuméricos.',
      );
      return;
    }

    final emailIngresado = _emailController.text.trim().isNotEmpty
        ? _emailController.text.trim()
        : ((_auth.currentUser ?? widget.existingUser)?.email ?? '').trim();
    if (emailIngresado.isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(emailIngresado)) {
      _validateAndJump(0, 'Ingresa un correo electrónico válido para crear tu acceso con contraseña.');
      return;
    }

    if (!_passValida ||
        _passController.text != _confirmPassController.text) {
      _validateAndJump(
        3,
        'Verifica que tu contraseña sea segura y coincida.',
      );
      return;
    }

    if (_rolSeleccionado == null) {
      _validateAndJump(4, 'Selecciona tu rol.');
      return;
    }

    if (_dniAnverso == null) {
      _validateAndJump(5, 'Debes adjuntar tu documento.');
      return;
    }

    if (_tipoDocumento == 'dni' && _dniReverso == null) {
      _validateAndJump(5, 'Debes adjuntar el reverso del DNI.');
      return;
    }

    if (_selfieFacial == null) {
      _validateAndJump(6, 'Completa la autenticación facial.');
      return;
    }

    if (_fotoPerfil == null) {
      _validateAndJump(7, 'Agrega una fotografía de perfil.');
      return;
    }

    if (_rolSeleccionado == 'proveedor') {
      if (!RegExp(r'^\d{11}$').hasMatch(_rucController.text.trim())) {
        _validateAndJump(_totalPages - 1, 'El RUC debe tener 11 dígitos.');
        return;
      }

      if (_razonSocialController.text.trim().isEmpty) {
        _validateAndJump(_totalPages - 1, 'Ingresa la razón social.');
        return;
      }
    }

    final initialUser = _auth.currentUser ?? widget.existingUser;

    if (initialUser == null) {
      _validateAndJump(0, 'Tu sesión ha expirado. Vuelve a autenticarte.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Se vincula el correo/contraseña a la sesión existente. No se crea un UID nuevo.
      User user = await _ensureEmailPasswordLinked(initialUser);
      final userRef = _firestore.collection('users').doc(user.uid);
      final existingDocument = await userRef.get();
      final existingData = existingDocument.data();
      final oldDocuments =
          (existingData?['documentos'] as Map<String, dynamic>?) ?? {};

      // Las imágenes/documentos se almacenan fuera de Firestore.
      // Cada archivo puede pesar hasta 10 MB.
      final profileImageUrl = await _uploadFileToStorage(
        _fotoPerfil, user.uid, 'perfil.jpg',
        previousUrl: existingData?['imagen'] as String?,
      );
      final frontDocumentUrl = await _uploadFileToStorage(
        _tipoDocumento == 'dni' ? _dniAnverso : null,
        user.uid, 'documento_anverso.jpg',
        previousUrl: oldDocuments['dni_anverso'] as String?,
      );
      final backDocumentUrl = await _uploadFileToStorage(
        _tipoDocumento == 'dni' ? _dniReverso : null,
        user.uid, 'documento_reverso.jpg',
        previousUrl: oldDocuments['dni_reverso'] as String?,
      );
      final passportUrl = await _uploadFileToStorage(
        _tipoDocumento == 'pasaporte' ? _dniAnverso : null,
        user.uid, 'pasaporte.jpg',
        previousUrl: oldDocuments['pasaporte'] as String?,
      );
      final backgroundUrl = await _uploadFileToStorage(
        _docAntecedentes, user.uid, 'antecedentes.jpg',
        previousUrl: oldDocuments['antecedentes'] as String?,
      );
      final faceImageUrl = await _uploadFileToStorage(
        _selfieFacial, user.uid, 'selfie_facial.jpg',
        previousUrl: oldDocuments['selfie_facial'] as String?,
      );

      final emailToSave = emailIngresado.isNotEmpty
          ? emailIngresado
          : (user.email ?? _emailGoogle);

      final data = <String, dynamic>{
        // El UID de Firebase Authentication es la clave única del registro.
        // Los métodos de acceso vinculados apuntan al mismo UID.
        'uid': user.uid,
        'email': emailToSave,
        'telefono': user.phoneNumber ??
            (_telefonoController.text.trim().isNotEmpty
                ? (_telefonoController.text.trim().startsWith('+')
                    ? _telefonoController.text.trim()
                    : '$_selectedCountryCode${_telefonoController.text.trim()}')
                : ''),
        'nombre': _nombreController.text.trim(),
        'apellidoPaterno': _apellidoPaternoController.text.trim(),
        'apellidoMaterno': _apellidoMaternoController.text.trim(),
        'fechaNacimiento': Timestamp.fromDate(_fechaNacimiento!),

        // Se conservan los nombres de campos usados por el registro anterior.
        'dni': _dniController.text.trim(),
        'numeroDocumento': _dniController.text.trim(),
        'tipoDocumento': _tipoDocumento,

        // arrayUnion evita borrar roles que ya existan en este mismo UID.
        'rol': _rolSeleccionado == 'cliente' ? 1 : 2,
        'roles': [_rolSeleccionado!],
        'rolNombre': _rolSeleccionado,
        'providerAvailable': _rolSeleccionado == 'proveedor',
        'especialidades': _puestosSeleccionados,
        'imagen': profileImageUrl,

        'documentos': {
          'dni_anverso': frontDocumentUrl,
          'dni_reverso': backDocumentUrl,
          'pasaporte': passportUrl,
          'antecedentes': backgroundUrl,
          'selfie_facial': faceImageUrl,
        },

        'dni_data': _tipoDocumento == 'dni' ? _dniData?.toMap() : null,

        // Mantiene el UID también en el arreglo histórico del esquema anterior.
        'uids': FieldValue.arrayUnion([user.uid]),
        'updatedAt': FieldValue.serverTimestamp(),
        'autenticacionCompletada': true,

        'authCompletada': {
          'google': _isGoogleLinked,
          'telefono': _isPhoneLinked,
          'email': emailToSave.isNotEmpty,
          'documento': _dniAnverso != null,
          'facial': _selfieFacial != null,
          'perfil': _fotoPerfil != null,
        },
      };

      // No se reemplaza la fecha de creación de un documento existente.
      data['createdAt'] =
          existingData?['createdAt'] ?? FieldValue.serverTimestamp();

      if (_rolSeleccionado == 'proveedor') {
        data['empresa'] = {
          'ruc': _rucController.text.trim(),
          'razonSocial': _razonSocialController.text.trim(),
          'nombreComercial': _nombreComercialController.text.trim(),
          'direccionFiscal': _direccionFiscalController.text.trim(),
          'representanteLegal': _representanteLegalController.text.trim(),
        };
      }

      // Un solo documento por UID: nunca se usa el correo como ID del documento.
      await userRef.set(data, SetOptions(merge: true));

      await _clearRegistrationData();

      if (!mounted) return;

      await _redirectToDashboard(user);
    } on FirebaseAuthException catch (e) {
      final message = e.code == 'email-already-in-use'
          ? 'Ese correo ya pertenece a otra cuenta. Inicia sesión con esa cuenta o usa otro correo.'
          : e.code == 'credential-already-in-use'
              ? 'Ese correo ya está vinculado a otro UID. No se combinaron las cuentas.'
              : 'Error de autenticación [${e.code}]: ${e.message}';
      _showMessage(message);
    } on FirebaseException catch (e) {
      final location = e.plugin == 'firebase_storage'
          ? 'Firebase Storage (revisa users/{uid}/documents/{archivo} y sus reglas)'
          : e.plugin == 'cloud_firestore'
              ? 'Cloud Firestore (revisa permisos de lectura/escritura de users/{uid})'
              : e.plugin;
      _showMessage('Error de Firebase [${e.code}] en $location: ${e.message}');
    } catch (e) {
      _showMessage('Error al completar el registro: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _clearRegistrationData() async {
    final prefs = await SharedPreferences.getInstance();
    const keys = [
      'page', 'nombre', 'ap_pat', 'ap_mat', 'documento', 'tipo_documento',
      'tel', 'email', 'email_user', 'rol', 'country', 'google', 'phone',
      'fecha', 'puestos', 'categoria', 'ruc', 'razon', 'comercial',
      'direccion', 'representante', 'foto_perfil', 'dni_anverso',
      'dni_reverso', 'antecedentes', 'selfie', 'lost_photo_type',
    ];
    for (final key in keys) {
      await prefs.remove(_registrationKey(key));
    }
    await _secureStorage.delete(key: _registrationKey('password'));
    await _secureStorage.delete(key: _registrationKey('confirm_password'));
    await prefs.remove('registration_active_email');

    final directory = await _getPhotoDirectory();
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }

  // ------------------------------------------------------------
  // NAVEGACIÓN
  // ------------------------------------------------------------

  void _validateAndJump(int page, String message) {
    if (!mounted) return;

    final safePage = page.clamp(0, _totalPages - 1);

    setState(() => _currentPage = safePage);
    _showMessage(message);

    if (_pageController.hasClients) {
      _pageController.jumpToPage(safePage);
    }

    _saveProgress();
  }

  Future<void> _nextPage() async {
    if (_isSaving) return;

    if (_currentPage == 2) {
      if (_nombreController.text.trim().isEmpty ||
          _apellidoPaternoController.text.trim().isEmpty ||
          !_documentoValido ||
          _fechaNacimiento == null) {
        _showMessage('Completa los datos personales y el documento.');
        return;
      }
    }

    if (_currentPage == 3) {
      final email = _emailController.text.trim().isNotEmpty
          ? _emailController.text.trim()
          : (_auth.currentUser?.email ?? '');
      if (email.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
        _showMessage('Ingresa un correo electrónico válido para crear tu acceso.');
        return;
      }
      if (!_passValida ||
          _passController.text != _confirmPassController.text) {
        _showMessage('Revisa los requisitos de contraseña.');
        return;
      }
      if (_auth.currentUser == null && widget.existingUser == null) {
        try {
          await _createEmailAccountIfNeeded();
        } on FirebaseAuthException catch (e) {
          final message = e.code == 'email-already-in-use'
              ? 'Este correo ya tiene una cuenta. Inicia sesión con ella o vincula Google/teléfono desde esa cuenta.'
              : 'No se pudo crear la cuenta [${e.code}]: ${e.message}';
          _showMessage(message);
          return;
        }
      }
    }

    if (_currentPage == 4 && _rolSeleccionado == null) {
      _showMessage('Selecciona Cliente o Proveedor.');
      return;
    }

    if (_currentPage == 5) {
      if (_dniAnverso == null ||
          (_tipoDocumento == 'dni' && _dniReverso == null)) {
        _showMessage('Completa la captura del documento.');
        return;
      }
    }

    if (_currentPage == 6 && _selfieFacial == null) {
      _showMessage('Debes completar la autenticación facial.');
      return;
    }

    if (_currentPage == 7 && _fotoPerfil == null) {
      _showMessage('Debes agregar tu foto de perfil.');
      return;
    }

    if (_currentPage < _totalPages - 1) {
      await _saveProgress();

      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    } else {
      await _saveData();
    }
  }

  Future<void> _exitToWelcome() async {
    try {
      await _auth.signOut();
    } catch (_) {}
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _saveProgress().catchError((Object error) {
        debugPrint('No se pudo guardar el progreso: $error');
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();

    _nombreController.dispose();
    _apellidoPaternoController.dispose();
    _apellidoMaternoController.dispose();
    _dniController.dispose();
    _telefonoController.dispose();
    _phoneAuthController.dispose();
    _emailController.dispose();
    _passController.dispose();
    _confirmPassController.dispose();

    _rucController.dispose();
    _razonSocialController.dispose();
    _nombreComercialController.dispose();
    _direccionFiscalController.dispose();
    _representanteLegalController.dispose();

    _searchProfesionController.dispose();

    super.dispose();
  }

  // ------------------------------------------------------------
  // INTERFAZ PRINCIPAL
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final azul = const Color(0xFF16345F);
    final paginas = _paginas();

    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        colorScheme: ColorScheme.fromSeed(
          seedColor: azul,
          primary: azul,
          secondary: const Color(0xFFF5A623),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: azul,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: const Text('InProject'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (_currentPage == 0) {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  _exitToWelcome();
                }
              } else {
                _pageController.previousPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.ease,
                );
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: _isSaving ? null : _exitToWelcome,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Salir'),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_currentPage > 0) _buildProgress(),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (page) {
                    setState(() => _currentPage = page);
                    _saveProgress();
                  },
                  children: paginas,
                ),
              ),
              if (_currentPage > 0) _buildNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    final total = _totalPages - 1;
    final progress = _currentPage / total;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Paso $_currentPage de $total'),
              ),
              Text('${(progress * 100).round()}%'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: progress),
        ],
      ),
    );
  }

  Widget _buildNavigation() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentPage > 0)
            TextButton(
              onPressed: _isSaving
                  ? null
                  : () => _pageController.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.ease,
                      ),
              child: const Text('Atrás'),
            )
          else
            const SizedBox(width: 60),
          ElevatedButton(
            onPressed: _isSaving ? null : _nextPage,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _currentPage == _totalPages - 1
                        ? 'Finalizar'
                        : 'Siguiente',
                  ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 0: AUTENTICACIÓN
  // ------------------------------------------------------------

  Widget _buildAuthPage() {
    return _scroll(
      Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.security, size: 75, color: Color(0xFFF5A623)),
          const SizedBox(height: 18),
          Text(
            _auth.currentUser != null || widget.existingUser != null
                ? 'Cuenta autenticada'
                : 'Crea tu cuenta',
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isAuthenticating ? null : _signInWithGoogle,
              icon: const Icon(Icons.g_mobiledata, size: 30),
              label: const Text('Continuar con Google'),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico (obligatorio para contraseña)',
              hintText: 'correo@ejemplo.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isAuthenticating ? null : _continueWithEmail,
              icon: const Icon(Icons.email_outlined),
              label: const Text('Continuar con correo electrónico'),
            ),
          ),
          const SizedBox(height: 20),
          const Text('O ingresa tu número de teléfono'),
          const SizedBox(height: 12),
          _phoneInput(),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isAuthenticating
                  ? null
                  : () => _sendPhoneCode(mode: 'login'),
              child: const Text('Enviar código SMS'),
            ),
          ),
          if (_isAuthenticating)
            const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }

  Widget _phoneInput() {
    return Row(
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
            if (value == null) return;
            setState(() => _selectedCountryCode = value);
            _saveProgress();
          },
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _phoneAuthController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Número de teléfono',
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 1: VINCULAR EL MÉTODO DE ACCESO ALTERNATIVO
  // ------------------------------------------------------------

  Widget _buildLinkAuthPage() {
    final hasBoth = _isGoogleLinked && _isPhoneLinked;
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.link_rounded, size: 66, color: Color(0xFFF5A623)),
          const SizedBox(height: 18),
          const Text('Vincula otro método (opcional)',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text('Puedes vincular Google y teléfono ahora o hacerlo después desde Información personal. Los dos métodos, cuando estén vinculados, usarán el mismo UID.'),
          const SizedBox(height: 20),
          if (_auth.currentUser != null || widget.existingUser != null)
            _accountLinkingSection()
          else
            const Text('Continúa con el registro. Cuando tu cuenta esté creada podrás vincular Google o tu teléfono usando el mismo UID.'),
          if (hasBoth)
            const ListTile(
              leading: Icon(Icons.verified, color: Colors.green),
              title: Text('Los dos métodos están verificados.'),
            ),
          if (_isAuthenticating)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _accountLinkingSection() {
    final user = _auth.currentUser ?? widget.existingUser;
    final googleLinked = user?.providerData.any(
          (provider) => provider.providerId == 'google.com',
        ) ?? _isGoogleLinked;
    final phoneLinked = (user?.phoneNumber?.isNotEmpty ?? false) ||
        (user?.providerData.any((provider) => provider.providerId == 'phone') ?? false) ||
        _isPhoneLinked;


    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(googleLinked ? Icons.verified : Icons.g_mobiledata,
              color: googleLinked ? Colors.green : null, size: 30),
          title: Text(googleLinked ? 'Google verificado' : 'Google no vinculado'),
          subtitle: Text(googleLinked ? 'Este Google ya pertenece a tu cuenta.' : 'Vincula Google a esta misma cuenta.'),
          trailing: googleLinked
              ? const Icon(Icons.check_circle, color: Colors.green)
              : OutlinedButton(
                  onPressed: _isAuthenticating ? null : _vincularCuentaGoogle,
                  child: const Text('Vincular'),
                ),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(phoneLinked ? Icons.verified : Icons.sms_outlined,
              color: phoneLinked ? Colors.green : null),
          title: Text(phoneLinked ? 'Teléfono verificado' : 'Teléfono no vinculado'),
          subtitle: Text(phoneLinked
              ? (user?.phoneNumber ?? _telefonoController.text)
              : 'Verifica tu número mediante SMS.'),
          trailing: phoneLinked
              ? const Icon(Icons.check_circle, color: Colors.green)
              : const SizedBox.shrink(),
        ),
        if (!phoneLinked) ...[
          _phoneInput(),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isAuthenticating ? null : () => _sendPhoneCode(mode: 'link'),
              icon: const Icon(Icons.sms_outlined),
              label: const Text('Verificar y vincular teléfono'),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Google: ${googleLinked ? "verificado" : "pendiente"} · Teléfono: ${phoneLinked ? "verificado" : "pendiente"}',
          style: TextStyle(
            color: googleLinked && phoneLinked ? Colors.green : Colors.orange.shade800,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 2: DATOS PERSONALES
  // ------------------------------------------------------------

  Widget _buildPersonalDataPage() {
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Información personal',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nombreController,
            decoration: const InputDecoration(labelText: 'Nombre'),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _apellidoPaternoController,
            decoration: const InputDecoration(labelText: 'Apellido paterno'),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _apellidoMaternoController,
            decoration: const InputDecoration(labelText: 'Apellido materno'),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: _tipoDocumento,
            decoration: const InputDecoration(
              labelText: 'Tipo de documento',
            ),
            items: const [
              DropdownMenuItem(
                value: 'dni',
                child: Text('DNI'),
              ),
              DropdownMenuItem(
                value: 'pasaporte',
                child: Text('Pasaporte'),
              ),
            ],
            onChanged: (value) async {
              if (value == null) return;

              setState(() {
                _tipoDocumento = value;
                _dniController.clear();
                _dniData = null;
                _dniAnverso = null;
                _dniReverso = null;
              });

              await _saveProgress();
            },
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _dniController,
            keyboardType: _tipoDocumento == 'dni'
                ? TextInputType.number
                : TextInputType.text,
            maxLength: _tipoDocumento == 'dni' ? 8 : 20,
            decoration: InputDecoration(
              labelText: 'Número de $_nombreDocumento',
              hintText: _tipoDocumento == 'dni' ? '12345678' : 'N12345678',
              helperText: _tipoDocumento == 'dni'
                  ? 'Debe contener exactamente 8 dígitos'
                  : 'Entre 6 y 20 caracteres alfanuméricos',
              errorText: _dniController.text.isEmpty ||
                      _documentoValido
                  ? null
                  : 'Formato de documento inválido',
            ),
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: 12),

          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              _fechaNacimiento == null
                  ? 'Fecha de nacimiento'
                  : '${_fechaNacimiento!.day}/'
                      '${_fechaNacimiento!.month}/'
                      '${_fechaNacimiento!.year}',
            ),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: DateTime(2000),
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
              );

              if (date != null) {
                setState(() => _fechaNacimiento = date);
                _saveProgress();
              }
            },
          ),

          const SizedBox(height: 12),
          const Divider(height: 32),
          const Text(
            'Métodos de acceso y verificación',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _accountLinkingSection(),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 3: CONTRASEÑA
  // ------------------------------------------------------------

  Widget _buildPasswordPage() {
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Crea tu contraseña',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico',
              hintText: 'correo@ejemplo.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _passController,
            obscureText: _obscurePass,
            onChanged: (value) {
              _checkPasswordStrength(value);
              _saveProgress();
            },
            decoration: InputDecoration(
              labelText: 'Contraseña',
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePass = !_obscurePass);
                },
                icon: Icon(
                  _obscurePass ? Icons.visibility : Icons.visibility_off,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: _passStrength,
            color: _passColor,
          ),
          Text(
            _passMessage,
            style: TextStyle(color: _passColor),
          ),
          const SizedBox(height: 16),
          _passwordRule('Mínimo 8 caracteres', 0),
          _passwordRule('Una mayúscula', 1),
          _passwordRule('Una minúscula', 2),
          _passwordRule('Un número', 3),
          _passwordRule('Un carácter especial', 4),
          const SizedBox(height: 18),
          TextField(
            controller: _confirmPassController,
            onChanged: (_) => _saveProgress(),
            obscureText: _obscurePass,
            decoration: const InputDecoration(
              labelText: 'Confirmar contraseña',
            ),
          ),
        ],
      ),
    );
  }

  Widget _passwordRule(String text, int index) {
    final valid = _passRules[index];

    return ListTile(
      dense: true,
      leading: Icon(
        valid ? Icons.check_circle : Icons.radio_button_unchecked,
        color: valid ? Colors.green : Colors.grey,
      ),
      title: Text(text),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 4: ROLES
  // ------------------------------------------------------------

  Widget _buildRolesPage() {
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '¿Cómo vas a usar InProject?',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Selecciona una opción.'),
          const SizedBox(height: 18),
          _roleCard(
            'Cliente',
            'Busco contratar servicios técnicos',
            Icons.person,
            'cliente',
          ),
          const SizedBox(height: 12),
          _roleCard(
            'Proveedor',
            'Ofrezco servicios y represento una empresa',
            Icons.work,
            'proveedor',
          ),
        ],
      ),
    );
  }

  Widget _roleCard(
    String title,
    String subtitle,
    IconData icon,
    String value,
  ) {
    final selected = _rolSeleccionado == value;

    return InkWell(
      onTap: () async {
        setState(() => _rolSeleccionado = value);
        await _saveProgress();
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected ? Colors.orange.shade50 : Colors.white,
          border: Border.all(
            color: selected ? Colors.orange : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 36),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(subtitle),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle, color: Colors.orange),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 5: DOCUMENTO
  // ------------------------------------------------------------

  Widget _buildDocumentPage() {
    final isDni = _tipoDocumento == 'dni';

    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isDni ? 'Documento de identidad (DNI)' : 'Pasaporte',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isDni
                ? 'Captura el anverso y reverso de tu DNI.'
                : 'Captura la página de datos personales de tu pasaporte.',
          ),
          const SizedBox(height: 18),

          DniCaptureWidget(
            key: ValueKey('documento_${_tipoDocumento}_anverso'),
            label: isDni
                ? 'DNI - Anverso'
                : 'Pasaporte - Página de datos',
            tipo: isDni ? 'anverso' : 'pasaporte',
            initial: _dniAnverso,
            onChanged: (file) {
              _savePhoto('dni_anverso', file);
            },
            onDniDetected: isDni
                ? (data) {
                    if (data == null || !mounted) return;

                    setState(() {
                      _dniData = data;

                      if (data.numeroDni.isNotEmpty) {
                        _dniController.text = data.numeroDni;
                      }

                      if (data.nombres.isNotEmpty) {
                        _nombreController.text = data.nombres;
                      }

                      if (data.apellidoPaterno.isNotEmpty) {
                        _apellidoPaternoController.text =
                            data.apellidoPaterno;
                      }

                      if (data.apellidoMaterno.isNotEmpty) {
                        _apellidoMaternoController.text =
                            data.apellidoMaterno;
                      }

                      if (data.fechaNacimiento != null) {
                        _fechaNacimiento = data.fechaNacimiento;
                      }
                    });

                    _saveProgress();
                  }
                : null,
          ),

          if (isDni) ...[
            const SizedBox(height: 18),
            DniCaptureWidget(
              key: const ValueKey('documento_dni_reverso'),
              label: 'DNI - Reverso',
              tipo: 'reverso',
              initial: _dniReverso,
              onChanged: (file) {
                _savePhoto('dni_reverso', file);
              },
            ),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 5: FACIAL
  // ------------------------------------------------------------

  Widget _buildFacialPage() {
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Autenticación facial',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Toma una fotografía de tu rostro siguiendo las instrucciones.',
          ),
          const SizedBox(height: 20),
          if (_dniAnverso != null)
            FaceAuthWidget(
              key: ValueKey('facial_${_dniAnverso!.path}'),
              dniAnverso: _dniAnverso!,
              onFaceCaptured: (file) {
                if (file == null) {
                  setState(() => _selfieFacial = null);
                  return;
                }

                _savePhoto('selfie', file);
              },
            )
          else
            const Text('Primero debes capturar tu documento.'),
          if (_selfieFacial != null)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Autenticación facial completada',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 6: FOTO DE PERFIL
  // ------------------------------------------------------------

  Widget _buildProfilePage() {
    return _scroll(
      Column(
        children: [
          const Text(
            'Foto de perfil',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          CircleAvatar(
            radius: 78,
            backgroundColor: Colors.grey.shade300,
            backgroundImage:
                _fotoPerfil != null ? FileImage(_fotoPerfil!) : null,
            child: _fotoPerfil == null
                ? const Icon(Icons.person, size: 65)
                : null,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () => _takePhoto(
                  'perfil',
                  ImageSource.camera,
                ),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Cámara'),
              ),
              ElevatedButton.icon(
                onPressed: () => _takePhoto(
                  'perfil',
                  ImageSource.gallery,
                ),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galería'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 7: ESPECIALIDADES CLIENTE
  // ------------------------------------------------------------

  Widget _buildEspecialidadesPage() {
    final puestos = _puestosPorCategoria[_selectedCategoria]!
        .where(
          (item) => item.toLowerCase().contains(
                _searchPuesto.toLowerCase(),
              ),
        )
        .toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Especialidades',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const Text('Selecciona hasta 5 puestos.'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategoria,
            isExpanded: true,
            items: _categorias
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(
                      item,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _selectedCategoria = value);
              _saveProgress();
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchProfesionController,
            decoration: const InputDecoration(
              labelText: 'Buscar puesto',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _searchPuesto = value),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: puestos.length,
              itemBuilder: (context, index) {
                final puesto = puestos[index];

                return CheckboxListTile(
                  title: Text(puesto),
                  value: _puestosSeleccionados.contains(puesto),
                  onChanged: (selected) {
                    setState(() {
                      if (selected == true) {
                        if (_puestosSeleccionados.length >= 5) {
                          _showMessage('Máximo 5 especialidades.');
                          return;
                        }
                        _puestosSeleccionados.add(puesto);
                      } else {
                        _puestosSeleccionados.remove(puesto);
                      }
                    });

                    _saveProgress();
                  },
                );
              },
            ),
          ),
          Text('Seleccionados: ${_puestosSeleccionados.length}/5'),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 7: BUSCO A PROVEEDOR
  // ------------------------------------------------------------

  Widget _buildBuscoAPage() {
    final puestos = _puestosPorCategoria.values
        .expand((items) => items)
        .toSet()
        .where(
          (item) => item.toLowerCase().contains(
                _searchPuesto.toLowerCase(),
              ),
        )
        .toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Busco a:',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const Text('Selecciona hasta 20 puestos que necesitas contratar.'),
          const SizedBox(height: 12),
          TextField(
            controller: _searchProfesionController,
            decoration: const InputDecoration(
              labelText: 'Buscar puesto',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _searchPuesto = value),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: puestos.length,
              itemBuilder: (context, index) {
                final puesto = puestos[index];

                return CheckboxListTile(
                  title: Text(puesto),
                  value: _puestosSeleccionados.contains(puesto),
                  onChanged: (selected) {
                    setState(() {
                      if (selected == true) {
                        if (_puestosSeleccionados.length >= 20) {
                          _showMessage('Máximo 20 puestos.');
                          return;
                        }
                        _puestosSeleccionados.add(puesto);
                      } else {
                        _puestosSeleccionados.remove(puesto);
                      }
                    });

                    _saveProgress();
                  },
                );
              },
            ),
          ),
          Text('Seleccionados: ${_puestosSeleccionados.length}/20'),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PÁGINA 8: EMPRESA
  // ------------------------------------------------------------

  Widget _buildEmpresaPage() {
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Datos de la empresa',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _rucController,
            keyboardType: TextInputType.number,
            maxLength: 11,
            decoration: const InputDecoration(
              labelText: 'RUC (11 dígitos)',
            ),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _razonSocialController,
            decoration: const InputDecoration(
              labelText: 'Razón social',
            ),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nombreComercialController,
            decoration: const InputDecoration(
              labelText: 'Nombre comercial',
            ),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _direccionFiscalController,
            decoration: const InputDecoration(
              labelText: 'Dirección fiscal',
            ),
            onChanged: (_) => _saveProgress(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _representanteLegalController,
            decoration: const InputDecoration(
              labelText: 'Representante legal',
            ),
            onChanged: (_) => _saveProgress(),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // CONTENEDOR RESPONSIVO
  // ------------------------------------------------------------

  Widget _scroll(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: SizedBox(
                width: double.infinity,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}