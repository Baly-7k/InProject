import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../main.dart';
import '../client/client_area.dart';
import '../client/client_theme.dart';
import '../design/brand.dart';
import '../profile.dart';
import '../provider/dashboard.dart';
import '../provider/provider_notifications.dart';

class CustomDashboard extends StatefulWidget {
  final String initialRole;
  final List<dynamic> userRoles;
  final Map<String, dynamic> userData;

  const CustomDashboard({
    super.key,
    required this.initialRole,
    required this.userRoles,
    required this.userData,
  });

  @override
  State<CustomDashboard> createState() => _CustomDashboardState();
}

class _CustomDashboardState extends State<CustomDashboard> {
  late String _currentRole;
  late List<String> _latestRoles;
  late final ProviderNotificationCenter _notificationCenter;
  int _selectedIndex = 0;
  int _jobsInitialSegment = 0;
  int _jobsSegmentKey = 0;

  bool get _isAdmin => _currentRole == 'admin';

  @override
  void initState() {
    super.initState();
    _currentRole = widget.initialRole;
    _latestRoles = _normalizedRoles(widget.userData);
    _notificationCenter = ProviderNotificationCenter(
      onOpenNotification: _handleOpenProviderNotification,
    );
    _syncNotificationListener();
  }

  @override
  void dispose() {
    _notificationCenter.dispose();
    super.dispose();
  }

  void _syncNotificationListener() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (_currentRole == 'proveedor' && uid != null) {
      unawaited(_notificationCenter.startListening(uid));
    } else {
      unawaited(_notificationCenter.stopListening());
    }
  }

  void _handleOpenProviderNotification(ProviderResponseNotification item) {
    if (!mounted) return;
    _notificationCenter.markAsRead(item.id);
    setState(() {
      if (_latestRoles.contains('proveedor')) {
        _currentRole = 'proveedor';
      }
      _selectedIndex = 1;
      _jobsInitialSegment = 1; // Abre directo la pestaña Postuladas
      _jobsSegmentKey++;
    });
  }

  // ---------------------------------------------------------------------------
  // CERRAR SESIÓN
  // ---------------------------------------------------------------------------

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();

    try {
      await GoogleSignIn.instance.signOut();
    } catch (e, stackTrace) {
      debugPrint('Error al cerrar sesión de Google: $e');
      debugPrintStack(stackTrace: stackTrace);
    }

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  // ---------------------------------------------------------------------------
  // CAMBIAR ENTRE CLIENTE Y PROVEEDOR
  // ---------------------------------------------------------------------------

  void _changeRole(String newRole) {
    if (newRole != 'cliente' && newRole != 'proveedor') {
      return;
    }

    if (!_latestRoles.contains(newRole)) {
      return;
    }

    setState(() {
      _currentRole = newRole;
      _selectedIndex = 0;
      _jobsInitialSegment = 0;
    });
    _syncNotificationListener();
  }

  Future<void> _activateProviderRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        <String, dynamic>{
          'roles': FieldValue.arrayUnion(<String>['proveedor']),
        },
        SetOptions(merge: true),
      );
      if (!mounted) return;
      if (!_latestRoles.contains('proveedor')) {
        _latestRoles = <String>[..._latestRoles, 'proveedor'];
      }
      _changeRole('proveedor');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Modo Proveedor activado!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo activar Modo Proveedor: $e')),
      );
    }
  }

  Future<void> _activateClientRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        <String, dynamic>{
          'roles': FieldValue.arrayUnion(<String>['cliente']),
          'rol': 1,
          'rolNombre': 'cliente',
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      if (!mounted) return;
      if (!_latestRoles.contains('cliente')) {
        _latestRoles = <String>[..._latestRoles, 'cliente'];
      }
      _changeRole('cliente');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('¡Modo Cliente activado!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo activar Modo Cliente: $e')),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // NORMALIZAR ROLES
  // ---------------------------------------------------------------------------

  List<String> _normalizedRoles(Map<String, dynamic> data) {
    final roleCode = data['rol'];

    if (roleCode == 4 || roleCode == '4') {
      return ['admin'];
    }

    final raw = data['roles'];
    final result = <String>[];

    if (raw is List) {
      for (final item in raw) {
        String? role;

        if (item == 1 || item == '1') {
          role = 'cliente';
        }

        if (item == 2 || item == '2') {
          role = 'proveedor';
        }

        if (item == 4 || item == '4') {
          role = 'admin';
        }

        final text = item.toString().trim().toLowerCase();

        if (text == 'admin' || text == 'administrador') {
          role = 'admin';
        }

        if (text == 'cliente' || text == 'proveedor') {
          role = text;
        }

        if (role != null && !result.contains(role)) {
          result.add(role);
        }
      }
    }

    if (result.contains('admin')) {
      return ['admin'];
    }

    if (result.isEmpty) {
      if (roleCode == 1 || roleCode == '1') {
        result.add('cliente');
      }

      if (roleCode == 2 || roleCode == '2') {
        result.add('proveedor');
      }
    }

    return result;
  }

  // ---------------------------------------------------------------------------
  // BUILD PRINCIPAL
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const WelcomeScreen();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Error al cargar perfil: ${snapshot.error}'),
            ),
          );
        }

        final currentData = snapshot.data?.data() ?? widget.userData;

        final currentRoles = _normalizedRoles(currentData);
        _latestRoles = currentRoles;

        // El administrador tiene prioridad.
        if (currentRoles.contains('admin') && _currentRole != 'admin') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _currentRole = 'admin';
                _selectedIndex = 0;
              });
            }
          });
        }

        // Si el rol actual ya no existe, cambiar a uno válido.
        if (!currentRoles.contains(_currentRole) && currentRoles.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _currentRole = currentRoles.first;
                _selectedIndex = 0;
              });
            }
          });
        }

        final imageUrl = currentData['imagen']?.toString() ?? '';
        ImageProvider? profileImage;
        if (imageUrl.startsWith('https://') || imageUrl.startsWith('http://')) {
          profileImage = NetworkImage(imageUrl);
        } else if (imageUrl.isNotEmpty) {
          // ignore: empty_catches
          try { profileImage = MemoryImage(base64Decode(imageUrl)); } catch (e) {}
        }

        final userName = currentData['nombre']?.toString() ?? 'Usuario';

        final displayedRole = currentRoles.contains('admin')
            ? 'admin'
            : _currentRole;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: InProjectColors.navy,
            foregroundColor: Colors.white,
            title: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundImage: profileImage,
                  backgroundColor: Colors.white,
                  child: profileImage == null
                      ? const Icon(Icons.person, color: InProjectColors.navy)
                      : null,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      displayedRole.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: InProjectColors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              if (_currentRole == 'proveedor')
                ProviderNotificationsBellButton(
                  center: _notificationCenter,
                  onPressed: () => showProviderNotificationsSheet(
                    context: context,
                    center: _notificationCenter,
                    onSelectNotification: _handleOpenProviderNotification,
                  ),
                ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (value) {
                  if (value == 'logout') {
                    _logout();
                  }
                  if (value == 'activate_provider') {
                    _activateProviderRole();
                  }
                  if (value == 'activate_client') {
                    _activateClientRole();
                  }
                  if (value.startsWith('rol_')) {
                    _changeRole(value.replaceFirst('rol_', ''));
                  }
                },
                itemBuilder: (context) {
                  final items = <PopupMenuEntry<String>>[];
                  final hasProviderRole = currentRoles.contains('proveedor');
                  final hasClientRole = currentRoles.contains('cliente');

                  // Cambiar de modalidad.
                  if (!_isAdmin && !currentRoles.contains('admin')) {
                    for (final role in currentRoles) {
                      if (role != _currentRole &&
                          (role == 'cliente' || role == 'proveedor')) {
                        final capitalized =
                            role[0].toUpperCase() + role.substring(1);

                        items.add(
                          PopupMenuItem(
                            value: 'rol_$role',
                            child: Text('Cambiar a $capitalized'),
                          ),
                        );
                      }
                    }
                    if (!hasProviderRole) {
                      items.add(
                        const PopupMenuItem(
                          value: 'activate_provider',
                          child: Text(
                            'Activar Modo Proveedor',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    }
                    if (!hasClientRole) {
                      items.add(
                        const PopupMenuItem(
                          value: 'activate_client',
                          child: Text(
                            'Activar Modo Cliente',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    }
                  }

                  if (items.isNotEmpty) {
                    items.add(const PopupMenuDivider());
                  }

                  items.add(
                    const PopupMenuItem(
                      value: 'logout',
                      child: Text(
                        'Cerrar Sesión',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  );

                  return items;
                },
              ),
            ],
          ),

          // -----------------------------------------------------------------
          // MENÚ LATERAL
          // -----------------------------------------------------------------
          drawer: Drawer(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                UserAccountsDrawerHeader(
                  accountName: Text(
                    userName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  accountEmail: Text(currentData['email']?.toString() ?? ''),
                  currentAccountPicture: CircleAvatar(
                    backgroundImage: profileImage,
                    backgroundColor: Colors.white,
                    child: profileImage == null
                        ? const Icon(Icons.person, size: 40, color: Colors.grey)
                        : null,
                  ),
                  decoration: const BoxDecoration(color: InProjectColors.navy),
                ),

                if (_isAdmin) ...[
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings),
                    title: const Text('Panel de administración'),
                    selected: _selectedIndex == 0,
                    onTap: () {
                      setState(() => _selectedIndex = 0);
                      Navigator.pop(context);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.people_alt_outlined),
                    title: const Text('Usuarios'),
                    selected: _selectedIndex == 1,
                    onTap: () {
                      setState(() => _selectedIndex = 1);
                      Navigator.pop(context);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.work_outline),
                    title: const Text('Proyectos'),
                    selected: _selectedIndex == 2,
                    onTap: () {
                      setState(() => _selectedIndex = 2);
                      Navigator.pop(context);
                    },
                  ),
                ] else ...[
                  ListTile(
                    leading: const Icon(Icons.dashboard),
                    title: const Text('Inicio'),
                    selected: _selectedIndex == 0,
                    onTap: () {
                      setState(() => _selectedIndex = 0);
                      Navigator.pop(context);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.work),
                    title: const Text('Mis Proyectos/Trabajos'),
                    selected: _selectedIndex == 1,
                    onTap: () {
                      setState(() => _selectedIndex = 1);
                      Navigator.pop(context);
                    },
                  ),
                ],

                const Divider(),

                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Mi Perfil'),
                  onTap: () {
                    Navigator.pop(context);

                    Future.delayed(const Duration(milliseconds: 100), () {
                      if (!mounted) return;

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) {
                            if (_currentRole != 'cliente') return const ProfileScreen();
                            final theme = Theme.of(context);
                            return Theme(
                              data: theme.copyWith(
                                scaffoldBackgroundColor: clientPaper,
                                colorScheme: theme.colorScheme.copyWith(
                                  primary: clientInk,
                                  secondary: clientAmber,
                                ),
                                textTheme: theme.textTheme.apply(fontFamily: 'Manrope'),
                                appBarTheme: theme.appBarTheme.copyWith(
                                  backgroundColor: Colors.white,
                                  foregroundColor: clientInk,
                                  titleTextStyle: const TextStyle(
                                    color: clientInk,
                                    fontFamily: 'Manrope',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              child: const ProfileScreen(clientLayout: true),
                            );
                          },
                        ),
                      );
                    });
                  },
                ),
              ],
            ),
          ),

          // -----------------------------------------------------------------
          // CONTENIDO + BANNER FLOTANTE TIPO CHAT (PROVEEDOR)
          // -----------------------------------------------------------------
          body: Stack(
            children: [
              _buildBody(currentData, currentRoles, uid),
              if (_currentRole == 'proveedor')
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: ListenableBuilder(
                    listenable: _notificationCenter,
                    builder: (context, _) {
                      final banner = _notificationCenter.activeBanner;
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeIn,
                        child: banner == null
                            ? const SizedBox.shrink()
                            : ProviderChatNotificationBanner(
                                key: ValueKey<String>(banner.id),
                                notification: banner,
                                onTap: () =>
                                    _handleOpenProviderNotification(banner),
                                onDismiss: _notificationCenter.dismissBanner,
                              ),
                      );
                    },
                  ),
                ),
            ],
          ),

          // -----------------------------------------------------------------
          // NAVEGACIÓN INFERIOR
          // -----------------------------------------------------------------
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            currentIndex: _selectedIndex.clamp(0, _isAdmin ? 2 : 3),
            onTap: (index) {
              setState(() {
                _selectedIndex = index;
                if (index == 1) _jobsInitialSegment = 0;
              });
            },
            selectedItemColor: InProjectColors.navy,
            unselectedItemColor: InProjectColors.muted,
            items: _isAdmin
                ? const [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.admin_panel_settings),
                      label: 'Admin',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.people),
                      label: 'Usuarios',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.work),
                      label: 'Proyectos',
                    ),
                  ]
                : [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.home_outlined),
                      activeIcon: Icon(Icons.home),
                      label: 'Inicio',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.work_outline),
                      activeIcon: Icon(Icons.work),
                      label: displayedRole == 'proveedor' ? 'Trabajos' : 'Proyectos',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.account_balance_wallet_outlined),
                      activeIcon: Icon(Icons.account_balance_wallet),
                      label: 'Billetera',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.help_outline),
                      activeIcon: Icon(Icons.help),
                      label: 'Ayuda',
                    ),
                  ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // CONTENIDO SEGÚN ROL Y PESTAÑA
  // ---------------------------------------------------------------------------

  Widget _buildBody(
    Map<String, dynamic> currentData,
    List<String> currentRoles,
    String uid,
  ) {
    if (_isAdmin) {
      switch (_selectedIndex) {
        case 1:
          return _AdminUsersView();

        case 2:
          return _AdminProjectsView();

        default:
          return _AdminOverview(data: currentData);
      }
    }

    // MODO PROVEEDOR
    if (_currentRole == 'proveedor') {
      return ProviderModuleView(
        selectedIndex: _selectedIndex,
        userData: currentData,
        userRoles: currentRoles,
        jobsInitialSegment: _jobsInitialSegment,
        jobsSegmentKey: _jobsSegmentKey,
        onNavigateTab: (index) {
          if (!mounted) return;
          setState(() {
            _selectedIndex = index.clamp(0, 3);
            if (_selectedIndex == 1) _jobsInitialSegment = 0;
          });
        },
        onSwitchRole: _changeRole,
      );
    }

    // MODO CLIENTE
    return ClientArea(
      index: _selectedIndex,
      userName: currentData['nombre']?.toString() ?? 'Usuario',
      accountId: uid,
      onNavigate: (index) => setState(() => _selectedIndex = index),
    );
  }
}

// -----------------------------------------------------------------------------
// PANEL DE ADMINISTRADOR
// -----------------------------------------------------------------------------

class _AdminOverview extends StatelessWidget {
  final Map<String, dynamic> data;

  const _AdminOverview({required this.data});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Dashboard de administrador',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text('Bienvenido, ${data['nombre'] ?? 'Administrador'}'),
        const SizedBox(height: 20),
        const Card(
          child: ListTile(
            leading: Icon(Icons.admin_panel_settings),
            title: Text('Acceso administrativo'),
            subtitle: Text(
              'Tu cuenta está identificada en Firestore con rol 4.',
            ),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.people_alt_outlined),
            title: Text('Gestión de usuarios'),
            subtitle: Text('Consulta la sección Usuarios del menú.'),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.work_outline),
            title: Text('Gestión de proyectos'),
            subtitle: Text('Consulta la sección Proyectos del menú.'),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// ADMINISTRACIÓN DE USUARIOS
// -----------------------------------------------------------------------------

class _AdminUsersView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Usuarios (${docs.length})',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...docs.map((doc) {
              final data = doc.data();

              final name = data['nombre']?.toString() ?? 'Sin nombre';

              final email = data['email']?.toString() ?? '';

              final role =
                  data['rol']?.toString() ??
                  (data['roles'] is List
                      ? (data['roles'] as List).join(', ')
                      : 'Sin rol');

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(name),
                  subtitle: Text('$email\nRol: $role'),
                  isThreeLine: true,
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// ADMINISTRACIÓN DE PROYECTOS
// -----------------------------------------------------------------------------

class _AdminProjectsView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('projects').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Proyectos (${docs.length})',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...docs.map((doc) {
              final data = doc.data();

              return Card(
                child: ListTile(
                  leading: const Icon(Icons.work_outline),
                  title: Text(data['title']?.toString() ?? 'Sin título'),
                  subtitle: Text(
                    '${data['category'] ?? 'Sin categoría'} · '
                    '${data['status'] ?? 'Sin estado'}',
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
