
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/wallet_widget.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _tab = 0;

  bool _authorized(Map<String, dynamic> data) {
    final rol = data['rol'];
    final roles = data['roles'];

    return rol == 4 ||
        rol == '4' ||
        (roles is List &&
            roles.any(
              (role) =>
                  role == 'admin' || role == 'administrador',
            ));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Sesión no iniciada.'),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text(
                'Error al verificar permisos: ${snapshot.error}',
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final document = snapshot.data!;

        if (!document.exists ||
            !_authorized(document.data() ?? {})) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Acceso denegado: se requiere rol admin o rol 4.',
              ),
            ),
          );
        }

        final userData = document.data() ?? {};
        final name = userData['nombre'] ?? 'Administrador';

        final pages = <Widget>[
          _overview(name.toString()),
          const _UsersPage(),
          const _ProjectsPage(),
          const _ProvidersPage(),
          const WalletWidget(),
        ];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Administración InProject'),
            actions: [
              IconButton(
                tooltip: 'Cerrar sesión',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                },
              ),
            ],
          ),
          drawer: Drawer(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: const BoxDecoration(
                    color: Color(0xFF16345B),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.admin_panel_settings,
                        color: Colors.white,
                        size: 36,
                      ),
                      const Spacer(),
                      Text(
                        name.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'ADMINISTRADOR',
                        style: TextStyle(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                _nav('Resumen', Icons.dashboard, 0),
                _nav('Usuarios', Icons.people, 1),
                _nav('Proyectos y moderación', Icons.work, 2),
                _nav('Proveedores', Icons.engineering, 3),
                _nav(
                  'Billetera',
                  Icons.account_balance_wallet,
                  4,
                ),
              ],
            ),
          ),
          body: IndexedStack(
            index: _tab,
            children: pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (index) {
              setState(() {
                _tab = index;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard),
                label: 'Resumen',
              ),
              NavigationDestination(
                icon: Icon(Icons.people),
                label: 'Usuarios',
              ),
              NavigationDestination(
                icon: Icon(Icons.work),
                label: 'Proyectos',
              ),
              NavigationDestination(
                icon: Icon(Icons.engineering),
                label: 'Proveedores',
              ),
              NavigationDestination(
                icon: Icon(Icons.account_balance_wallet),
                label: 'Billetera',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _nav(String label, IconData icon, int index) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: _tab == index,
      onTap: () {
        setState(() {
          _tab = index;
        });
        Navigator.pop(context);
      },
    );
  }

  Widget _overview(String name) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Hola, $name',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Resumen operativo de solicitudes, proveedores y usuarios.',
        ),
        const SizedBox(height: 16),
        _stat('Usuarios', 'users', Icons.people),
        _stat('Proyectos', 'projects', Icons.work),
        _stat(
          'Proveedores',
          'provider_profiles',
          Icons.engineering,
        ),
      ],
    );
  }

  Widget _stat(
    String label,
    String collection,
    IconData icon,
  ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection(collection)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: ListTile(
              leading: Icon(icon),
              title: Text(label),
              subtitle: const Text('No se pudo cargar el conteo.'),
            ),
          );
        }

        return Card(
          child: ListTile(
            leading: Icon(
              icon,
              color: const Color(0xFF16345B),
            ),
            title: Text(label),
            trailing: Text(
              '${snapshot.data?.docs.length ?? 0}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// USUARIOS
// ============================================================

class _UsersPage extends StatelessWidget {
  const _UsersPage();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final users = snapshot.data!.docs;

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Text(
              'Usuarios (${users.length})',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...users.map((document) {
              final data = document.data();

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person),
                  ),
                  title: Text(
                    '${data['nombre'] ?? 'Sin nombre'} '
                    '${data['apellidoPaterno'] ?? ''}',
                  ),
                  subtitle: Text(
                    '${data['email'] ?? ''}\n'
                    'UID: ${document.id}\n'
                    'Rol: ${data['rol'] ?? data['roles'] ?? '—'}',
                  ),
                  isThreeLine: true,
                  onTap: () {
                    _editUser(
                      context,
                      document.id,
                      data,
                    );
                  },
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _editUser(
    BuildContext context,
    String uid,
    Map<String, dynamic> data,
  ) async {
    final nameController = TextEditingController(
      text: data['nombre']?.toString() ?? '',
    );

    final emailController = TextEditingController(
      text: data['email']?.toString() ?? '',
    );

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Editar datos visibles'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                  ),
                ),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo',
                  ),
                ),
              ],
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
                  try {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .update({
                      'nombre': nameController.text.trim(),
                      'email': emailController.text.trim(),
                      'updatedAt': FieldValue.serverTimestamp(),
                    });

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Usuario actualizado.'),
                        ),
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'No se pudo actualizar el usuario: $error',
                          ),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      );
    } finally {
      nameController.dispose();
      emailController.dispose();
    }
  }
}

// ============================================================
// PROYECTOS Y MODERACIÓN
// ============================================================

class _ProjectsPage extends StatelessWidget {
  const _ProjectsPage();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final projects = snapshot.data!.docs;

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Text(
              'Solicitudes (${projects.length})',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...projects.map((document) {
              final data = document.data();
              final status = data['status']?.toString() ?? '—';

              return Card(
                child: ExpansionTile(
                  title: Text(
                    data['title']?.toString() ?? 'Sin título',
                  ),
                  subtitle: Text(
                    '${data['category'] ?? ''} · $status',
                  ),
                  children: [
                    ListTile(
                      title: const Text('Descripción'),
                      subtitle: Text(
                        data['description']?.toString() ?? '—',
                      ),
                    ),
                    ListTile(
                      title: const Text('Cobertura'),
                      subtitle: Text(
                        '${data['coverageScope'] ?? ''} · '
                        '${data['department'] ?? ''} / '
                        '${data['province'] ?? ''} / '
                        '${data['district'] ?? ''}',
                      ),
                    ),
                    ListTile(
                      title: const Text('Modalidad'),
                      subtitle: Text(
                        '${data['serviceMode'] ?? ''} · '
                        '${data['providerTypeTarget'] ?? ''}',
                      ),
                    ),
                    ListTile(
                      title: const Text('Cliente'),
                      subtitle: Text(
                        data['clientId']?.toString() ?? '—',
                      ),
                    ),
                    if (status == 'pending_review')
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () {
                                _moderate(
                                  context,
                                  document.id,
                                  true,
                                );
                              },
                              icon: const Icon(Icons.check),
                              label: const Text('Aprobar (24 h)'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                _moderate(
                                  context,
                                  document.id,
                                  false,
                                );
                              },
                              icon: const Icon(Icons.close),
                              label: const Text('Rechazar'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _moderate(
    BuildContext context,
    String projectId,
    bool approve,
  ) async {
    try {
      final callable = FirebaseFunctions.instance
          .httpsCallable('moderateProject');

      await callable.call({
        'projectId': projectId,
        'action': approve ? 'publish' : 'reject',
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Proyecto aprobado y enviado a publicación.'
                : 'Proyecto rechazado.',
          ),
        ),
      );
    } on FirebaseFunctionsException catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error de moderación: ${error.message ?? error.code}',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo moderar: $error'),
        ),
      );
    }
  }
}

// ============================================================
// PROVEEDORES
// ============================================================

class _ProvidersPage extends StatelessWidget {
  const _ProvidersPage();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('provider_profiles')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final providers = snapshot.data!.docs;

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Text(
              'Perfiles de proveedor (${providers.length})',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...providers.map((document) {
              final data = document.data();
              final specialties =
                  data['specialties'] ?? data['especialidades'] ?? [];

              final verified = data['verified'] == true;

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: verified
                        ? Colors.green.shade100
                        : Colors.grey.shade200,
                    child: Icon(
                      Icons.engineering,
                      color: verified
                          ? Colors.green.shade800
                          : Colors.grey.shade700,
                    ),
                  ),
                  title: Text(
                    data['displayName']?.toString() ??
                        data['nombre']?.toString() ??
                        document.id,
                  ),
                  subtitle: Text(
                    'Especialidades: $specialties\n'
                    'Verificado: ${verified ? 'Sí' : 'No'}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Administrar proveedor',
                    onSelected: (value) {
                      _updateVerification(
                        context,
                        document.reference,
                        value == 'verify',
                      );
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'verify',
                        child: Text('Verificar'),
                      ),
                      PopupMenuItem(
                        value: 'reject',
                        child: Text('Quitar verificación'),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _updateVerification(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
    bool verify,
  ) async {
    try {
      await reference.update({
        'verified': verify,
        'verificationStatus': verify ? 'verified' : 'rejected',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            verify
                ? 'Proveedor verificado.'
                : 'Verificación retirada.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No se pudo actualizar el proveedor: $error',
          ),
        ),
      );
    }
  }
}
