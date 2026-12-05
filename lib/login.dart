import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'register.dart';
import 'widgets/custom_dashboard.dart';
import 'main.dart';


List<String> _loginRolesForDashboard(Map<String, dynamic> data) {
  // El código numérico es la fuente de verdad si está presente.
  final roleCode = data['rol'];
  if (roleCode == 1 || roleCode == '1') return ['cliente'];
  if (roleCode == 2 || roleCode == '2') return ['proveedor'];

  final raw = data['roles'];
  if (raw is List) {
    final roles = raw.map((value) {
      if (value == 1 || value == '1') return 'cliente';
      if (value == 2 || value == '2') return 'proveedor';
      return value.toString();
    }).where((value) => value == 'cliente' || value == 'proveedor').toSet().toList();
    return roles;
  }
  return [];
}

// -----------------------------------------------------------------------------
// INPROJECT - PALETA VISUAL
// -----------------------------------------------------------------------------

const Color _inProjectNavy = Color(0xFF16345B);
const Color _inProjectNavyDark = Color(0xFF102A4C);
const Color _inProjectCream = Color(0xFFFFF1C9);
const Color _inProjectBackground = Color(0xFFF5F7FB);
const Color _inProjectText = Color(0xFF20242B);
const Color _inProjectMuted = Color(0xFF718096);
const Color _inProjectWhite = Color(0xFFFFFFFF);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _signInWithEmailPassword() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showError('Ingresa tu correo y contraseña.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('Firebase no devolvió el usuario.');
      await _resolveAndNavigate(user);
    } on FirebaseAuthException catch (e) {
      final message = e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential'
          ? 'Correo o contraseña incorrectos.'
          : 'Error de acceso [${e.code}]: ${e.message}';
      _showError(message);
    } catch (e) {
      _showError('No se pudo iniciar sesión: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // GOOGLE SIGN-IN
  // ============================================================

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      await GoogleSignIn.instance.initialize();

      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      const List<String> scopes = <String>['email'];

      final GoogleSignInClientAuthorization authorization =
          await googleUser.authorizationClient.authorizeScopes(scopes);

      final credential = GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      await _resolveAndNavigate(userCredential.user!);
    } catch (e) {
      _showError('Error al iniciar con Google: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // SMS — LÓGICA ORIGINAL INTACTA
  // ============================================================

  Future<void> _sendCode() async {
    if (_phoneController.text.isEmpty) {
      _showError('Ingresa un número de teléfono');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: '+51${_phoneController.text.trim()}',
        verificationCompleted: (PhoneAuthCredential credential) async {
          UserCredential userCredential =
              await _auth.signInWithCredential(credential);

          await _resolveAndNavigate(userCredential.user!);
        },
        verificationFailed: (FirebaseAuthException e) {
          _showError('Error de verificación: ${e.message}');

          if (mounted) setState(() => _isLoading = false);
        },
        codeSent: (String verificationId, int? resendToken) {
          if (mounted) setState(() => _isLoading = false);
          _showCodeDialog(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      _showError('Error al enviar SMS: $e');

      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCodeDialog(String verificationId) {
    final TextEditingController codeController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _inProjectWhite,
        surfaceTintColor: _inProjectWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Ingresa el código SMS',
          style: TextStyle(
            color: _inProjectNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: TextField(
          controller: codeController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: InputDecoration(
            hintText: '123456',
            labelText: 'Código de verificación',
            filled: true,
            fillColor: _inProjectBackground,
            counterText: '',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              codeController.dispose();

              if (mounted) setState(() => _isLoading = false);
            },
            child: const Text(
              'Cancelar',
              style: TextStyle(color: _inProjectMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _inProjectNavy,
              foregroundColor: _inProjectWhite,
            ),
            onPressed: () async {
              final code = codeController.text.trim();

              if (code.isEmpty) return;

              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);

              try {
                PhoneAuthCredential credential =
                    PhoneAuthProvider.credential(
                  verificationId: verificationId,
                  smsCode: code,
                );

                UserCredential userCredential =
                    await _auth.signInWithCredential(credential);

                await _resolveAndNavigate(userCredential.user!);
              } catch (e) {
                _showError('Código incorrecto');
              } finally {
                codeController.dispose();

                if (mounted) setState(() => _isLoading = false);
              }
            },
            child: const Text('Verificar'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RESOLUCIÓN DE USUARIO — ANTI-MEZCLA DE CREDENCIALES
  // ============================================================

  Future<void> _resolveAndNavigate(User user) async {
    // 1) ¿Existe doc con este UID?
    DocumentSnapshot userDoc =
        await _firestore.collection('users').doc(user.uid).get();

    if (userDoc.exists) {
      await _promptPasswordAndNavigate(userDoc);
      return;
    }

    // Google y teléfono deben estar vinculados al mismo UID. No se buscan
    // perfiles mediante consultas globales por correo/teléfono.
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterScreen(existingUser: user),
      ),
    );
  }

  Future<void> _promptPasswordAndNavigate(DocumentSnapshot userDoc) async {
    // La autenticación ya fue verificada por Firebase y el documento se buscó
    // por el mismo UID. No se fusionan cuentas ni se comparan correos/teléfonos.
    _navigateToDashboard(userDoc);
  }

  void _navigateToDashboard(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    List<String> roles = _loginRolesForDashboard(data);

    if (roles.isNotEmpty && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomDashboard(
            initialRole: roles.first.toString(),
            userRoles: roles,
            userData: data,
          ),
        ),
      );
    } else if (mounted) {
      // Sin roles → completar registro.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterScreen(existingUser: _auth.currentUser),
        ),
      );
    }
  }

  // ============================================================
  // RECUPERAR CONTRASEÑA
  // ============================================================

  void _showForgotPasswordDialog() {
    final TextEditingController emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _inProjectWhite,
        surfaceTintColor: _inProjectWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Recuperar contraseña',
          style: TextStyle(
            color: _inProjectNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Correo electrónico',
            hintText: 'correo@ejemplo.com',
            filled: true,
            fillColor: _inProjectBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              emailController.dispose();
            },
            child: const Text(
              'Cancelar',
              style: TextStyle(color: _inProjectMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _inProjectNavy,
              foregroundColor: _inProjectWhite,
            ),
            onPressed: () async {
              if (emailController.text.isNotEmpty) {
                try {
                  await _auth.sendPasswordResetEmail(
                    email: emailController.text.trim(),
                  );

                  if (!mounted) return;

                  Navigator.pop(dialogContext);
                  emailController.dispose();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Correo enviado. Revisa tu bandeja.',
                      ),
                    ),
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              }
            },
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _inProjectNavyDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _inProjectBackground,
      appBar: AppBar(
        backgroundColor: _inProjectNavy,
        foregroundColor: _inProjectWhite,
        elevation: 0,
        title: const Text(
          'Iniciar sesión',
          style: TextStyle(
            color: _inProjectWhite,
            fontSize: 21,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const WelcomeScreen()),
            (route) => false,
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 54,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Encabezado de la pantalla.
                    const Text(
                      '¡Qué bueno tenerte de vuelta!',
                      style: TextStyle(
                        color: _inProjectNavy,
                        fontSize: 27,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Inicia sesión para continuar con tus proyectos y '
                      'conectar con profesionales.',
                      style: TextStyle(
                        color: _inProjectMuted,
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Franja informativa.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: _inProjectCream,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            color: _inProjectNavy,
                            size: 23,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Accede de forma segura a tu cuenta de InProject.',
                              style: TextStyle(
                                color: _inProjectText,
                                fontSize: 13,
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),

                    // Tarjeta de acceso.
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _inProjectWhite,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFE8ECF2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            // ignore: deprecated_member_use
                            color: _inProjectNavy.withOpacity(0.055),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Continúa con tu cuenta',
                            style: TextStyle(
                              color: _inProjectNavy,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 17),

                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Correo electrónico',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: _isLoading ? null : _signInWithEmailPassword,
                            child: const Text('Iniciar sesión con correo'),
                          ),
                          const SizedBox(height: 18),

                          // Acceso mediante Google.
                          OutlinedButton.icon(
                            onPressed: _isLoading ? null : _signInWithGoogle,
                            icon: const Icon(
                              Icons.g_mobiledata_rounded,
                              size: 30,
                            ),
                            label: const Text('Continuar con Google'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _inProjectText,
                              backgroundColor: _inProjectWhite,
                              minimumSize: const Size(
                                double.infinity,
                                56,
                              ),
                              side: const BorderSide(
                                color: Color(0xFFE1E6EF),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                          ),
                          const SizedBox(height: 23),

                          // Separador.
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(
                                  color: Color(0xFFE1E6EF),
                                  thickness: 1,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                ),
                                child: Text(
                                  'O CONTINÚA CON TELÉFONO',
                                  style: TextStyle(
                                    color: _inProjectMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(
                                  color: Color(0xFFE1E6EF),
                                  thickness: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          const Text(
                            'Número de teléfono',
                            style: TextStyle(
                              color: _inProjectText,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 9),

                          // Campo de teléfono con prefijo de Perú.
                          TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            maxLength: 9,
                            decoration: InputDecoration(
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(left: 15, right: 10),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.phone_iphone_rounded,
                                      color: _inProjectMuted,
                                      size: 21,
                                    ),
                                    SizedBox(width: 9),
                                    Text(
                                      '+51',
                                      style: TextStyle(
                                        color: _inProjectNavy,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    SizedBox(
                                      height: 24,
                                      child: VerticalDivider(
                                        color: Color(0xFFDCE2EA),
                                        width: 1,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              hintText: '987 654 321',
                              counterText: '',
                              filled: true,
                              fillColor: _inProjectBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 17,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE5E9F0),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15),
                                borderSide: const BorderSide(
                                  color: _inProjectNavy,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 17),

                          // Enviar código SMS.
                          ElevatedButton(
                            onPressed: _isLoading ? null : _sendCode,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _inProjectNavy,
                              foregroundColor: _inProjectWhite,
                              minimumSize: const Size(
                                double.infinity,
                                56,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: _inProjectWhite,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('Enviar código'),
                                      SizedBox(width: 9),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 19,
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Recuperación de contraseña.
                    Center(
                      child: TextButton(
                        onPressed: _showForgotPasswordDialog,
                        style: TextButton.styleFrom(
                          foregroundColor: _inProjectNavy,
                        ),
                        child: const Text(
                          '¿Olvidaste tu contraseña?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Center(
                      child: Text(
                        'InProject · Conectando talento y soluciones',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _inProjectMuted,
                          fontSize: 11,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}