import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/misc.dart';
import '../utils/constants.dart';
import '../utils/library_exception.dart';
import '../utils/i18n.dart';

class PickedFile {
  final String name;
  final Uint8List bytes;
  const PickedFile(this.name, this.bytes);
}

String fileExtension(String name) =>
    name.contains('.') ? name.split('.').last.toLowerCase() : '';

/// Vérifie le type et la taille. Renvoie un message d'erreur ou null.
String? validateFile(String name, int size, List<String> extensions) {
  if (!extensions.contains(fileExtension(name))) {
    return tr(
        'Format refusé. Formats acceptés : {0}.', [extensions.join(', ')]);
  }
  if (size <= 0) return tr('Ce fichier est vide.');
  if (size > LibraryConfig.maxUploadBytes) {
    return tr('Fichier trop lourd (5 Mo maximum).');
  }
  return null;
}

class FileService {
  final FirebaseFirestore _db;
  FileService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _documents =>
      _db.collection('documents');

  /// Ouvre le sélecteur. Renvoie null si l'utilisateur annule.
  Future<PickedFile?> pick(List<String> extensions) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    final error = validateFile(file.name, file.size, extensions);
    if (error != null) throw LibraryException(error);
    final bytes = file.bytes;
    if (bytes == null) {
      throw LibraryException(tr('Impossible de lire ce fichier.'));
    }
    return PickedFile(file.name, bytes);
  }

  /// Envoie le fichier et renvoie son adresse et son chemin.
  Future<(String url, String path)> upload(
    PickedFile file,
    String folder,
  ) async {
    final extension = fileExtension(file.name);
    final path = '$folder/${DateTime.now().millisecondsSinceEpoch}.$extension';
    final ref = FirebaseStorage.instance.ref(path);
    await ref.putData(
      file.bytes,
      SettableMetadata(
        contentType: extension == 'pdf'
            ? 'application/pdf'
            : extension == 'png'
                ? 'image/png'
                : 'image/jpeg',
      ),
    );
    return (await ref.getDownloadURL(), path);
  }

  Stream<List<LibraryDocument>> watchDocuments() =>
      _documents.orderBy('createdAt', descending: true).snapshots().map(
            (snapshot) => snapshot.docs
                .map((d) => LibraryDocument.fromMap(d.id, d.data()))
                .toList(),
          );

  Future<void> addDocument(String title, String url, {String path = ''}) =>
      _documents.add({
        'title': title,
        'url': url,
        'storagePath': path,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> deleteDocument(LibraryDocument document) async {
    await _documents.doc(document.id).delete();
    if (document.storagePath.isNotEmpty) {
      await FirebaseStorage.instance.ref(document.storagePath).delete();
    }
  }
}
