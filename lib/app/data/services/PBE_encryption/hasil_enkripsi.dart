import 'dart:io';

class HasilEnkripsi {
  final File file;
  final String originalName;
  final String encryptedName;
  final String size;
  final String? mimeType;
  final DateTime encryptedAt;

  const HasilEnkripsi({
    required this.file,
    required this.originalName,
    required this.encryptedName,
    required this.size,
    this.mimeType,
    required this.encryptedAt,
  });
}