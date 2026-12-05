import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'login.dart';
import 'register.dart';
import 'widgets/custom_dashboard.dart';


List<String> _rolesForDashboard(Map<String, dynamic> data) {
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
// INPROJECT - CONFIGURACIÓN PRINCIPAL
// -----------------------------------------------------------------------------

const Color inProjectNavy = Color(0xFF16345B);
const Color inProjectNavyDark = Color(0xFF102A4C);
const Color inProjectCream = Color(0xFFFFF1C9);
const Color inProjectBackground = Color(0xFFF5F7FB);
const Color inProjectText = Color(0xFF20242B);
const Color inProjectMuted = Color(0xFF718096);
const Color inProjectWhite = Color(0xFFFFFFFF);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'InProject',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'PE'),
        Locale('en', 'US'),
      ],
      locale: const Locale('es', 'PE'),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: inProjectBackground,
        primaryColor: inProjectNavy,
        colorScheme: ColorScheme.fromSeed(
          seedColor: inProjectNavy,
          primary: inProjectNavy,
          secondary: inProjectCream,
          surface: inProjectWhite,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: inProjectNavy,
          foregroundColor: inProjectWhite,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: inProjectWhite,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: IconThemeData(color: inProjectWhite),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: inProjectNavy,
            fontWeight: FontWeight.w800,
          ),
          headlineMedium: TextStyle(
            color: inProjectNavy,
            fontWeight: FontWeight.w700,
          ),
          bodyLarge: TextStyle(
            color: inProjectText,
            height: 1.45,
          ),
          bodyMedium: TextStyle(
            color: inProjectText,
            height: 1.4,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: inProjectWhite,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE1E6EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE1E6EF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: inProjectNavy,
              width: 1.6,
            ),
          ),
          labelStyle: const TextStyle(color: inProjectMuted),
          hintStyle: const TextStyle(color: Color(0xFF9AA4B2)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: inProjectNavy,
            foregroundColor: inProjectWhite,
            elevation: 0,
            minimumSize: const Size(0, 56),
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: inProjectNavy,
            minimumSize: const Size(0, 56),
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            side: const BorderSide(
              color: inProjectNavy,
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: inProjectNavy,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// -----------------------------------------------------------------------------
// CONTROL DE AUTENTICACIÓN Y REDIRECCIÓN
// Se conserva la lógica original de Firebase y la vinculación de UID.
// -----------------------------------------------------------------------------

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return const WelcomeScreen();
        }

        // Cada perfil se consulta exclusivamente por el UID autenticado.
        // Nunca se fusionan perfiles por coincidencia de correo o teléfono.
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(snapshot.data!.uid)
              .get(),
          builder: (context, docSnapshot) {
            if (docSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            if (docSnapshot.hasData && docSnapshot.data!.exists) {
              final data =
                  docSnapshot.data!.data() as Map<String, dynamic>;
              final roles = _rolesForDashboard(data);

              if (roles.isNotEmpty) {
                return CustomDashboard(
                  initialRole: roles.first.toString(),
                  userRoles: roles,
                  userData: data,
                );
              }

              // Tiene documento pero sin roles → completar registro.
              return RegisterScreen(existingUser: snapshot.data);
            }

            // Cuenta autenticada sin perfil: continuar el registro con este UID.
            return RegisterScreen(existingUser: snapshot.data);
          },
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// PANTALLA DE CARGA
// -----------------------------------------------------------------------------

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: inProjectBackground,
      body: Center(
        child: CircularProgressIndicator(
          color: inProjectNavy,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PANTALLA DE BIENVENIDA
// Diseño adaptado a la identidad visual de la referencia de InProject.
// -----------------------------------------------------------------------------

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: inProjectBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Encabezado principal azul oscuro.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(26, 24, 26, 30),
              decoration: const BoxDecoration(
                color: inProjectNavy,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'InProject',
                    style: TextStyle(
                      color: inProjectWhite,
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      // ignore: deprecated_member_use
                      color: inProjectWhite.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        // ignore: deprecated_member_use
                        color: inProjectWhite.withOpacity(0.18),
                      ),
                    ),
                    child: const Icon(
                      Icons.handyman_rounded,
                      color: inProjectWhite,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Conecta con profesionales técnicos',
                    style: TextStyle(
                      color: inProjectWhite,
                      fontSize: 27,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Encuentra o brinda servicios técnicos de confianza, '
                    'de manera sencilla y segura.',
                    style: TextStyle(
                      // ignore: deprecated_member_use
                      color: inProjectWhite.withOpacity(0.86),
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            // Franja informativa crema.
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              decoration: BoxDecoration(
                color: inProjectCream,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: inProjectNavy,
                    size: 23,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Una comunidad para conectar necesidades y soluciones.',
                      style: TextStyle(
                        color: inProjectText,
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Contenido y acciones.
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 52,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              '¡Bienvenido!',
                              style: TextStyle(
                                color: inProjectNavy,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Comienza ahora y descubre todo lo que puedes '
                              'hacer con InProject.',
                              style: TextStyle(
                                color: inProjectMuted,
                                fontSize: 15,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 25),

                            // Tarjeta de iniciar sesión.
                            _WelcomeActionCard(
                              icon: Icons.login_rounded,
                              title: '¿Ya tienes una cuenta?',
                              description:
                                  'Ingresa para continuar con tus proyectos '
                                  'y servicios.',
                              buttonText: 'Iniciar sesión',
                              isPrimary: true,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 16),

                            // Tarjeta de registro.
                            _WelcomeActionCard(
                              icon: Icons.person_add_alt_1_rounded,
                              title: '¿Eres nuevo en InProject?',
                              description:
                                  'Crea tu cuenta y comienza a conectar con '
                                  'la comunidad.',
                              buttonText: 'Comenzar ahora',
                              isPrimary: false,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const RegisterScreen(),
                                  ),
                                );
                              },
                            ),
                            const Spacer(),
                            const SizedBox(height: 28),
                            const Center(
                              child: Text(
                                'InProject · Conectando talento y soluciones',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: inProjectMuted,
                                  fontSize: 11,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// COMPONENTE DE ACCIÓN DE BIENVENIDA
// -----------------------------------------------------------------------------

class _WelcomeActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String buttonText;
  final bool isPrimary;
  final VoidCallback onPressed;

  const _WelcomeActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.isPrimary,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: inProjectWhite,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: const Color(0xFFE8ECF2),
        ),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: inProjectNavy.withOpacity(0.055),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isPrimary
                      // ignore: deprecated_member_use
                      ? inProjectNavy.withOpacity(0.09)
                      : const Color(0xFFFFF5DD),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: inProjectNavy,
                  size: 25,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: inProjectText,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              color: inProjectMuted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            child: isPrimary
                ? ElevatedButton(
                    onPressed: onPressed,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(buttonText),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 19),
                      ],
                    ),
                  )
                : OutlinedButton(
                    onPressed: onPressed,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(buttonText),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 19),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}