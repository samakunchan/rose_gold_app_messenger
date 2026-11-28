import 'package:equatable/equatable.dart';

class EncryptedMediaAttachment extends Equatable {
  const new({
    required this.storagePath,
    required this.fileKeyBase64,
    required this.nonceBase64,
    required this.fileName,
    required this.fileSize,
    required this.mimeType,
    this.isDeleted = false,
  });

  factory fromJson(Map<String, dynamic> json) {
    return .new(
      storagePath: json['storage_path'] as String,
      fileKeyBase64: json['file_key'] as String,
      nonceBase64: json['nonce'] as String,
      fileName: json['file_name'] as String,
      fileSize: (json['file_size'] as num).toInt(),
      mimeType: json['mime_type'] as String,
      isDeleted: (json['is_deleted'] as bool?) ?? false,
    );
  }

  final String storagePath;
  final String fileKeyBase64;
  final String nonceBase64;
  final String fileName;
  final int fileSize;
  final String mimeType;
  final bool isDeleted;

  EncryptedMediaAttachment copyWith({
    String? storagePath,
    String? fileKeyBase64,
    String? nonceBase64,
    String? fileName,
    int? fileSize,
    String? mimeType,
    bool? isDeleted,
  }) {
    return EncryptedMediaAttachment(
      storagePath: storagePath ?? this.storagePath,
      fileKeyBase64: fileKeyBase64 ?? this.fileKeyBase64,
      nonceBase64: nonceBase64 ?? this.nonceBase64,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'storage_path': storagePath,
    'file_key': fileKeyBase64,
    'nonce': nonceBase64,
    'file_name': fileName,
    'file_size': fileSize,
    'mime_type': mimeType,
    'is_deleted': isDeleted,
  };

  @override
  List<Object?> get props => <Object?>[
    storagePath,
    fileKeyBase64,
    nonceBase64,
    fileName,
    fileSize,
    mimeType,
    isDeleted,
  ];
}
