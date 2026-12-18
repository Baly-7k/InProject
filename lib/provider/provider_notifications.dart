import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../design/brand.dart';

/// Modelo de una respuesta del cliente sobre la postulación del proveedor.
class ProviderResponseNotification {
  const ProviderResponseNotification({
    required this.id,
    required this.projectId,
    required this.projectTitle,
    required this.senderName,
    required this.status,
    required this.message,
    required this.timestamp,
    this.quotedAmountCents,
    this.read = false,
  });

  final String id;
  final String projectId;
  final String projectTitle;
  final String senderName;
  final String status; // 'accepted' | 'rejected' | 'info'
  final String message;
  final DateTime timestamp;
  final int? quotedAmountCents;
  final bool read;

  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';

  String get headline => isAccepted
      ? '¡Postulación aceptada!'
      : (isRejected ? 'Respuesta a tu postulación' : 'Actualización de solicitud');

  String get formattedTime {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  ProviderResponseNotification copyWith({bool? read}) =>
      ProviderResponseNotification(
        id: id,
        projectId: projectId,
        projectTitle: projectTitle,
        senderName: senderName,
        status: status,
        message: message,
        timestamp: timestamp,
        quotedAmountCents: quotedAmountCents,
        read: read ?? this.read,
      );
}

/// Centro de notificaciones en tiempo real para el Proveedor.
///
/// Escucha los cambios de estado en `projects/{id}/applications/{uid}` y en
/// `users/{uid}/notifications`, mostrando:
/// 1. Notificación emergente del sistema Android (estilo Messenger/WhatsApp).
/// 2. Banner flotante tipo chat dentro de la app.
/// 3. Historial y contador en la campanita del AppBar.
class ProviderNotificationCenter extends ChangeNotifier {
  ProviderNotificationCenter({
    this.enablePlatformPlugin = true,
    this.onOpenNotification,
  });

  final bool enablePlatformPlugin;
  ValueChanged<ProviderResponseNotification>? onOpenNotification;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _pluginInitialized = false;

  String? _listeningUid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _projectsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _userNotifsSub;
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
      _appSubs =
      <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};
  final Map<String, String> _projectTitles = <String, String>{};

  final Map<String, String> _lastKnownStatuses = <String, String>{};
  final Set<String> _notifiedEventKeys = <String>{};
  final List<ProviderResponseNotification> _items =
      <ProviderResponseNotification>[];

  ProviderResponseNotification? _activeBanner;
  Timer? _bannerTimer;
  int _nextAndroidId = 1000;

  List<ProviderResponseNotification> get items =>
      List<ProviderResponseNotification>.unmodifiable(_items);

  int get unreadCount => _items.where((item) => !item.read).length;

  ProviderResponseNotification? get activeBanner => _activeBanner;

  /// Inicializa el canal Android estilo mensajería y solicita permiso en Android 13+.
  Future<void> initializePlatformNotifications() async {
    if (!enablePlatformPlugin || _pluginInitialized || kIsWeb) return;
    try {
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final targetId = response.payload;
          if (targetId == null || targetId.isEmpty) return;
          final found = _items.where((n) => n.id == targetId).firstOrNull;
          if (found != null) {
            markAsRead(found.id);
            onOpenNotification?.call(found);
          }
        },
      );

      final androidImpl =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      _pluginInitialized = true;
    } catch (e) {
      debugPrint('No se pudo inicializar flutter_local_notifications: $e');
    }
  }

  /// Comienza a escuchar respuestas reales en Firestore para [uid].
  Future<void> startListening(String uid) async {
    if (uid.trim().isEmpty) return;
    if (_listeningUid == uid) return;

    await stopListening();
    _listeningUid = uid;
    await _loadPersistedState(uid);
    await initializePlatformNotifications();

    if (Firebase.apps.isEmpty) return;

    final firestore = FirebaseFirestore.instance;
    _projectsSub = firestore
        .collection('projects')
        .where('status', isEqualTo: 'published')
        .snapshots()
        .listen(
      (snapshot) {
        if (_listeningUid != uid) return;
        _syncProjectListeners(uid, snapshot.docs);
      },
      onError: (Object error) {
        debugPrint('Error escuchando proyectos para notificaciones: $error');
      },
    );

    _userNotifsSub = firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .listen(
      (snapshot) {
        if (_listeningUid != uid) return;
        for (final doc in snapshot.docs) {
          _ingestCloudNotification(doc.id, doc.data());
        }
      },
      onError: (_) {
        // Silencioso si todavía no hay notificaciones generadas por Cloud Functions.
      },
    );
  }

  void _syncProjectListeners(
    String uid,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> projectDocs,
  ) {
    final activeIds = <String>{};
    for (final projectDoc in projectDocs) {
      final projectId = projectDoc.id;
      activeIds.add(projectId);
      final title =
          projectDoc.data()['title']?.toString().trim() ?? 'Solicitud de proyecto';
      _projectTitles[projectId] = title;

      if (_appSubs.containsKey(projectId)) continue;
      _appSubs[projectId] = projectDoc.reference
          .collection('applications')
          .doc(uid)
          .snapshots()
          .listen(
        (appSnap) {
          if (_listeningUid != uid || !appSnap.exists) return;
          final data = appSnap.data();
          if (data == null) return;
          final reviewedTs = data['reviewedAt'] ?? data['updatedAt'];
          processApplicationSnapshot(
            projectId: projectId,
            projectTitle: _projectTitles[projectId] ?? title,
            status: data['status']?.toString() ?? 'submitted',
            quotedAmountCents: (data['quotedAmountCents'] as num?)?.toInt(),
            reviewedAt:
                reviewedTs is Timestamp ? reviewedTs.toDate() : DateTime.now(),
          );
        },
        onError: (Object error) {
          debugPrint('Error escuchando postulación $projectId: $error');
        },
      );
    }

    final removedIds =
        _appSubs.keys.where((id) => !activeIds.contains(id)).toList();
    for (final id in removedIds) {
      _appSubs.remove(id)?.cancel();
    }
  }

  /// Procesa un cambio de estado en una postulación (apto también para pruebas unitarias).
  bool processApplicationSnapshot({
    required String projectId,
    required String projectTitle,
    required String status,
    int? quotedAmountCents,
    DateTime? reviewedAt,
  }) {
    final normalizedStatus = status.trim().toLowerCase();
    final previousStatus = _lastKnownStatuses[projectId];
    _lastKnownStatuses[projectId] = normalizedStatus;

    if (normalizedStatus != 'accepted' && normalizedStatus != 'rejected') {
      _persistState();
      return false;
    }

    final eventKey = 'app_${projectId}_$normalizedStatus';
    final alreadyNotified = _notifiedEventKeys.contains(eventKey);
    if (alreadyNotified && previousStatus == normalizedStatus) {
      return false;
    }
    if (alreadyNotified) {
      return false;
    }

    _notifiedEventKeys.add(eventKey);
    _persistState();

    final amountText = quotedAmountCents != null && quotedAmountCents > 0
        ? ' (S/ ${(quotedAmountCents / 100).toStringAsFixed(2)})'
        : '';

    final body = normalizedStatus == 'accepted'
        ? 'El cliente aceptó tu propuesta$amountText. Toca para ver los detalles.'
        : 'El cliente eligió otra propuesta para este proyecto.';

    final item = ProviderResponseNotification(
      id: eventKey,
      projectId: projectId,
      projectTitle: projectTitle,
      senderName: 'Cliente • $projectTitle',
      status: normalizedStatus,
      message: body,
      timestamp: reviewedAt ?? DateTime.now(),
      quotedAmountCents: quotedAmountCents,
      read: false,
    );

    _dispatchNotification(item);
    return true;
  }

  void _ingestCloudNotification(String docId, Map<String, dynamic> data) {
    final eventKey = 'fn_$docId';
    if (_notifiedEventKeys.contains(eventKey)) return;
    _notifiedEventKeys.add(eventKey);
    _persistState();

    final ts = data['createdAt'];
    final item = ProviderResponseNotification(
      id: eventKey,
      projectId: data['projectId']?.toString() ?? '',
      projectTitle: data['projectTitle']?.toString() ?? 'Proyecto InProject',
      senderName: data['senderName']?.toString() ?? 'InProject',
      status: data['status']?.toString() ?? 'info',
      message: data['message']?.toString() ??
          'Tienes una nueva actualización sobre tu postulación.',
      timestamp: ts is Timestamp ? ts.toDate() : DateTime.now(),
      read: data['read'] == true,
    );

    if (!item.read) {
      _dispatchNotification(item);
    } else {
      _items.insert(0, item);
      notifyListeners();
    }
  }

  /// Simula una respuesta del cliente (útil para presentar o validar la alerta en vivo).
  void simulateClientResponse({
    String projectTitle = 'PRUEBA CLIENTE',
    bool accepted = true,
    int quotedAmountCents = 100000,
  }) {
    final now = DateTime.now();
    final item = ProviderResponseNotification(
      id: 'demo_${now.microsecondsSinceEpoch}',
      projectId: 'demo_preview',
      projectTitle: projectTitle,
      senderName: 'Cliente • $projectTitle',
      status: accepted ? 'accepted' : 'rejected',
      message: accepted
          ? '¡Aceptaron tu cotización de S/ ${(quotedAmountCents / 100).toStringAsFixed(2)}! Toca para revisar.'
          : 'El cliente cerró la evaluación y seleccionó otra propuesta.',
      timestamp: now,
      quotedAmountCents: quotedAmountCents,
      read: false,
    );
    _dispatchNotification(item);
  }

  void _dispatchNotification(ProviderResponseNotification item) {
    _items.removeWhere((existing) => existing.id == item.id);
    _items.insert(0, item);
    _activeBanner = item;
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 7), () {
      if (_activeBanner?.id == item.id) {
        _activeBanner = null;
        notifyListeners();
      }
    });
    notifyListeners();
    unawaited(_showAndroidChatNotification(item));
  }

  Future<void> _showAndroidChatNotification(
    ProviderResponseNotification item,
  ) async {
    if (!enablePlatformPlugin || kIsWeb) return;
    if (!_pluginInitialized) {
      await initializePlatformNotifications();
    }
    if (!_pluginInitialized) return;

    try {
      final sender = Person(
        name: item.senderName,
        key: 'client_${item.projectId}',
        important: true,
      );
      const self = Person(
        name: 'Tú (Proveedor)',
        key: 'provider_self',
      );
      final messagingStyle = MessagingStyleInformation(
        self,
        conversationTitle: item.projectTitle,
        groupConversation: false,
        messages: <Message>[
          Message(item.message, item.timestamp, sender),
        ],
      );

      final androidDetails = AndroidNotificationDetails(
        'inproject_provider_responses',
        'Respuestas de postulaciones',
        channelDescription:
            'Alertas en tiempo real cuando un cliente responde tu postulación.',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        ticker: item.headline,
        color: item.isAccepted ? InProjectColors.success : InProjectColors.navy,
        styleInformation: messagingStyle,
      );

      await _localNotifications.show(
        id: _nextAndroidId++,
        title: '${item.headline} • ${item.projectTitle}',
        body: item.message,
        notificationDetails: NotificationDetails(android: androidDetails),
        payload: item.id,
      );
    } catch (e) {
      debugPrint('Error mostrando notificación Android: $e');
    }
  }

  void dismissBanner() {
    _bannerTimer?.cancel();
    if (_activeBanner != null) {
      _activeBanner = null;
      notifyListeners();
    }
  }

  void markAsRead(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    if (!_items[index].read) {
      _items[index] = _items[index].copyWith(read: true);
    }
    if (_activeBanner?.id == id) {
      _activeBanner = null;
      _bannerTimer?.cancel();
    }
    notifyListeners();
  }

  void markAllAsRead() {
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].read) {
        _items[i] = _items[i].copyWith(read: true);
        changed = true;
      }
    }
    if (_activeBanner != null) {
      _activeBanner = null;
      _bannerTimer?.cancel();
      changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<void> _loadPersistedState(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawStatuses = prefs.getString('provider_app_statuses_$uid');
      _lastKnownStatuses.clear();
      if (rawStatuses != null && rawStatuses.isNotEmpty) {
        final decoded = jsonDecode(rawStatuses);
        if (decoded is Map) {
          decoded.forEach((key, value) {
            _lastKnownStatuses[key.toString()] = value.toString();
          });
        }
      }
      final rawNotified =
          prefs.getStringList('provider_notified_events_$uid') ?? <String>[];
      _notifiedEventKeys
        ..clear()
        ..addAll(rawNotified);
    } catch (_) {}
  }

  Future<void> _persistState() async {
    final uid = _listeningUid;
    if (uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'provider_app_statuses_$uid',
        jsonEncode(_lastKnownStatuses),
      );
      await prefs.setStringList(
        'provider_notified_events_$uid',
        _notifiedEventKeys.toList(),
      );
    } catch (_) {}
  }

  Future<void> stopListening() async {
    _listeningUid = null;
    await _projectsSub?.cancel();
    _projectsSub = null;
    await _userNotifsSub?.cancel();
    _userNotifsSub = null;
    for (final sub in _appSubs.values) {
      await sub.cancel();
    }
    _appSubs.clear();
    _projectTitles.clear();
    _bannerTimer?.cancel();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    unawaited(stopListening());
    super.dispose();
  }
}

/// Banner flotante superior estilo WhatsApp / Messenger cuando llega una respuesta.
class ProviderChatNotificationBanner extends StatelessWidget {
  const ProviderChatNotificationBanner({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onDismiss,
  });

  final ProviderResponseNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final accent = notification.isAccepted
        ? InProjectColors.success
        : (notification.isRejected
            ? InProjectColors.orange
            : InProjectColors.navy);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Dismissible(
          key: ValueKey<String>('banner_${notification.id}'),
          direction: DismissDirection.horizontal,
          onDismissed: (_) => onDismiss(),
          child: Material(
            elevation: 8,
            shadowColor: Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(18),
            color: Colors.white,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 1.3,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: accent.withValues(alpha: 0.14),
                          child: Icon(
                            notification.isAccepted
                                ? Icons.check_circle
                                : (notification.isRejected
                                    ? Icons.mark_chat_read_outlined
                                    : Icons.notifications_active),
                            color: accent,
                            size: 24,
                          ),
                        ),
                        Positioned(
                          right: -1,
                          bottom: -1,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: InProjectColors.success,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '${notification.headline} · ${notification.projectTitle}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: InProjectColors.navy,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                notification.formattedTime,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: InProjectColors.success,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            notification.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.25,
                              color: InProjectColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: InProjectColors.muted,
                      ),
                      onPressed: onDismiss,
                      tooltip: 'Cerrar aviso',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Campanita en el AppBar con contador rojo de respuestas sin leer.
class ProviderNotificationsBellButton extends StatelessWidget {
  const ProviderNotificationsBellButton({
    super.key,
    required this.center,
    required this.onPressed,
  });

  final ProviderNotificationCenter center;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: center,
      builder: (context, _) {
        final count = center.unreadCount;
        return IconButton(
          tooltip: 'Notificaciones',
          onPressed: onPressed,
          icon: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              const Icon(Icons.notifications_outlined, color: Colors.white),
              if (count > 0)
                Positioned(
                  right: -5,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: InProjectColors.navy, width: 1.2),
                    ),
                    constraints: const BoxConstraints(minWidth: 18),
                    child: Text(
                      count > 9 ? '9+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Hoja modal con la bandeja de respuestas del cliente estilo mensajería.
Future<void> showProviderNotificationsSheet({
  required BuildContext context,
  required ProviderNotificationCenter center,
  required ValueChanged<ProviderResponseNotification> onSelectNotification,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        child: ListenableBuilder(
          listenable: center,
          builder: (context, _) {
            final items = center.items;
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.72,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD0D8E4),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'Respuestas de clientes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: InProjectColors.navy,
                            ),
                          ),
                        ),
                        if (center.unreadCount > 0)
                          TextButton(
                            onPressed: center.markAllAsRead,
                            child: const Text('Marcar leídas'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Column(
                          children: <Widget>[
                            const Icon(
                              Icons.chat_bubble_outline,
                              size: 42,
                              color: InProjectColors.muted,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Aún no recibes respuestas',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: InProjectColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Cuando un cliente acepte o responda tu postulación, te avisaremos aquí y con alerta emergente.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: InProjectColors.muted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, index) {
                            final item = items[index];
                            final accent = item.isAccepted
                                ? InProjectColors.success
                                : (item.isRejected
                                    ? InProjectColors.error
                                    : InProjectColors.navy);
                            return Material(
                              color: item.read
                                  ? Colors.white
                                  : const Color(0xFFF2F7FF),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  center.markAsRead(item.id);
                                  Navigator.pop(sheetCtx);
                                  onSelectNotification(item);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: item.read
                                          ? InProjectColors.border
                                          : accent.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      CircleAvatar(
                                        backgroundColor:
                                            accent.withValues(alpha: 0.14),
                                        child: Icon(
                                          item.isAccepted
                                              ? Icons.check_circle_outline
                                              : Icons.chat_outlined,
                                          color: accent,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Row(
                                              children: <Widget>[
                                                Expanded(
                                                  child: Text(
                                                    item.projectTitle,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          InProjectColors.navy,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  item.formattedTime,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: item.read
                                                        ? FontWeight.w400
                                                        : FontWeight.w700,
                                                    color: item.read
                                                        ? InProjectColors.muted
                                                        : InProjectColors.success,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.message,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: InProjectColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!item.read) ...<Widget>[
                                        const SizedBox(width: 8),
                                        Container(
                                          width: 9,
                                          height: 9,
                                          decoration: const BoxDecoration(
                                            color: InProjectColors.success,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: InProjectColors.navy,
                        side: const BorderSide(color: InProjectColors.border),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        center.simulateClientResponse();
                      },
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Simular respuesta de cliente (demo)'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}
