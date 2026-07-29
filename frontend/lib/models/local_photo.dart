class LocalPhoto {
  final List<int> bytes;
  final String name;
  final String mimeType;
  final String? storageUrl;
  final bool isUploading;

  const LocalPhoto({
    required this.bytes,
    required this.name,
    required this.mimeType,
    this.storageUrl,
    this.isUploading = false,
  });

  LocalPhoto copyWith({
    List<int>? bytes,
    String? name,
    String? mimeType,
    String? storageUrl,
    bool? isUploading,
  }) {
    return LocalPhoto(
      bytes: bytes ?? this.bytes,
      name: name ?? this.name,
      mimeType: mimeType ?? this.mimeType,
      storageUrl: storageUrl ?? this.storageUrl,
      isUploading: isUploading ?? this.isUploading,
    );
  }
}
