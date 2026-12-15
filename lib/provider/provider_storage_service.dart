import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';

/// Límite máximo permitido por `storage.rules` (10 MB).
const int providerMaxImageBytes = 10 * 1024 * 1024;

bool isRemoteMediaUrl(String? value) {
  final text = (value ?? '').trim();
  return text.startsWith('https://') || text.startsWith('http://');
}

/// Sube un archivo local o migra un Base64 heredado hacia Firebase Storage.
/// Devuelve la URL de descarga (`https://...`) o cadena vacía si no hay archivo.
Future<String> uploadOrKeepProviderImage({
  File? pickedFile,
  required String? existingValue,
  required String uid,
  required String storagePath,
  required String originalName,
}) async {
  if (Firebase.apps.isEmpty) {
    return (existingValue ?? '').trim();
  }

  final storageRef = FirebaseStorage.instance.ref().child(storagePath);
  final metadata = SettableMetadata(
    contentType: 'image/jpeg',
    cacheControl: 'private,max-age=86400',
    customMetadata: <String, String>{
      'uid': uid,
      'originalName': originalName,
    },
  );

  if (pickedFile != null && await pickedFile.exists()) {
    final size = await pickedFile.length();
    if (size >= providerMaxImageBytes) {
      throw StateError(
        '$originalName supera el límite de 10 MB permitido en Storage.',
      );
    }
    final snapshot = await storageRef.putFile(pickedFile, metadata);
    return snapshot.ref.getDownloadURL();
  }

  final old = (existingValue ?? '').trim();
  if (old.isEmpty) return '';
  if (isRemoteMediaUrl(old)) return old;

  // Migración automática si existía una imagen heredada en Base64.
  final normalized = old.startsWith('data:')
      ? old.substring(old.indexOf(',') + 1)
      : old;
  final bytes = base64Decode(base64.normalize(normalized));
  if (bytes.length >= providerMaxImageBytes) {
    throw StateError('$originalName supera el límite de 10 MB.');
  }
  final snapshot = await storageRef.putData(bytes, metadata);
  return snapshot.ref.getDownloadURL();
}

/// Elimina de Firebase Storage una URL previa sin bloquear si ya no existe.
Future<void> deleteStorageUrlSilently(String? url) async {
  if (Firebase.apps.isEmpty || !isRemoteMediaUrl(url)) return;
  try {
    await FirebaseStorage.instance.refFromURL(url!.trim()).delete();
  } catch (_) {}
}

/// Sincroniza únicamente los campos públicos permitidos en `provider_profiles/{uid}`.
/// Nunca incluye DNI, antecedentes ni documentos privados.
Future<void> syncPublicProviderProfile({
  required User user,
  required Map<String, dynamic> userData,
  List<String>? specialties,
  Map<String, dynamic>? location,
  Map<String, dynamic>? coverage,
  List<Map<String, dynamic>>? tariffs,
  List<Map<String, dynamic>>? portfolio,
}) async {
  if (Firebase.apps.isEmpty) return;

  final ref =
      FirebaseFirestore.instance.collection('provider_profiles').doc(user.uid);
  final existing = await ref.get();

  final fullName = <String>[
    userData['nombre']?.toString() ?? '',
    userData['apellidoPaterno']?.toString() ?? '',
  ].where((s) => s.trim().isNotEmpty).join(' ');

  final photoUrl = userData['imagen']?.toString().trim() ?? '';

  final payload = <String, dynamic>{
    'providerId': user.uid,
    if (fullName.isNotEmpty)
      'displayName': fullName
    else if ((user.displayName ?? '').trim().isNotEmpty)
      'displayName': user.displayName!.trim(),
    if (isRemoteMediaUrl(photoUrl)) 'photoURL': photoUrl,
    'specialties': ?specialties,
    'location': ?location,
    'coverage': ?coverage,
    'tariffs': ?tariffs,
    'portfolio': ?portfolio,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  if (!existing.exists) {
    await ref.set(<String, dynamic>{
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } else {
    await ref.update(payload);
  }
}

/// Resuelve [ImageProvider] desde una URL remota o Base64 heredado.
ImageProvider? resolveProviderImageProvider(String? source) {
  final text = (source ?? '').trim();
  if (text.isEmpty) return null;
  if (isRemoteMediaUrl(text)) {
    return NetworkImage(text);
  }
  try {
    final normalized =
        text.startsWith('data:') ? text.substring(text.indexOf(',') + 1) : text;
    return MemoryImage(base64Decode(base64.normalize(normalized)));
  } catch (_) {
    return null;
  }
}

/// Renderiza una imagen desde Storage URL, archivo local o Base64 heredado.
Widget buildProviderImageWidget(
  String? source, {
  File? localFile,
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
}) {
  if (localFile != null) {
    return Image.file(
      localFile,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (_, _, _) => const _BrokenPreview(),
    );
  }

  final text = (source ?? '').trim();
  if (isRemoteMediaUrl(text)) {
    return Image.network(
      text,
      fit: fit,
      width: width,
      height: height,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
      errorBuilder: (_, _, _) => const _BrokenPreview(),
    );
  }

  if (text.isNotEmpty) {
    try {
      final normalized = text.startsWith('data:')
          ? text.substring(text.indexOf(',') + 1)
          : text;
      return Image.memory(
        base64Decode(base64.normalize(normalized)),
        fit: fit,
        width: width,
        height: height,
      );
    } catch (_) {}
  }

  return const _BrokenPreview();
}

class _BrokenPreview extends StatelessWidget {
  const _BrokenPreview();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.broken_image_outlined,
        size: 36,
        color: InProjectColors.muted,
      ),
    );
  }
}
