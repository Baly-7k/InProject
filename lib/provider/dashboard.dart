import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/custom_dashboard.dart';
import 'provider_home_tab.dart';
import 'provider_jobs_tab.dart';
import 'provider_wallet_help_tabs.dart';

/// Contenedor principal de las 4 pestañas del módulo de Proveedor dentro de [CustomDashboard].
class ProviderModuleView extends StatelessWidget {
  const ProviderModuleView({
    super.key,
    required this.selectedIndex,
    required this.userData,
    required this.userRoles,
    required this.onNavigateTab,
    required this.onSwitchRole,
    this.jobsInitialSegment = 0,
    this.jobsSegmentKey = 0,
  });

  final int selectedIndex;
  final Map<String, dynamic> userData;
  final List<dynamic> userRoles;
  final ValueChanged<int> onNavigateTab;
  final ValueChanged<String> onSwitchRole;
  final int jobsInitialSegment;
  final int jobsSegmentKey;

  @override
  Widget build(BuildContext context) {
    return switch (selectedIndex) {
      0 => ProviderHomeTab(
          userData: userData,
          userRoles: userRoles,
          onNavigateTab: onNavigateTab,
          onSwitchRole: onSwitchRole,
        ),
      1 => ProviderJobsTab(
          userData: userData,
          initialSegmentIndex: jobsInitialSegment,
          segmentSelectionKey: jobsSegmentKey,
        ),
      2 => const ProviderWalletPendingTab(),
      _ => const ProviderHelpTab(),
    };
  }
}

class ProviderDashboard extends StatefulWidget {
  const ProviderDashboard({super.key});

  @override
  State<ProviderDashboard> createState() => _ProviderDashboardState();
}

class _ProviderDashboardState extends State<ProviderDashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Map<String, dynamic>? _userData;
  List<dynamic> _userRoles = <dynamic>[];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!mounted) return;
      if (doc.exists) {
        setState(() {
          _userData = doc.data() as Map<String, dynamic>;
          _userRoles = _userData!['roles'] ?? <dynamic>[];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_userData == null) {
      return const Scaffold(
        body: Center(child: Text('Error: No se encontraron datos del usuario.')),
      );
    }

    return CustomDashboard(
      initialRole: 'proveedor',
      userRoles: _userRoles,
      userData: _userData!,
    );
  }
}
