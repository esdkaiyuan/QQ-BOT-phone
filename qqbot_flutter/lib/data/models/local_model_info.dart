class LocalModelInfo {
  final String name;
  final String path;
  final int sizeBytes;
  final String source;

  const LocalModelInfo({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.source,
  });

  double get sizeGB => sizeBytes / 1024 / 1024 / 1024;

  String get sizeLabel {
    if (sizeBytes <= 0) return '未知大小';
    if (sizeGB >= 1) return '${sizeGB.toStringAsFixed(2)} GB';
    return '${(sizeBytes / 1024 / 1024).toStringAsFixed(0)} MB';
  }

  String get quantization {
    final match = RegExp(r'\(([^)]+)\)').firstMatch(name);
    if (match != null) return match.group(1) ?? '';
    final fileMatch = RegExp(r'(Q\d(?:_[A-Z])?(?:_[A-Z])?)', caseSensitive: false)
        .firstMatch(name);
    return fileMatch?.group(1)?.toUpperCase() ?? '';
  }

  factory LocalModelInfo.fromMap(Map<dynamic, dynamic> map) {
    final path = map['path']?.toString() ?? '';
    return LocalModelInfo(
      name: map['name']?.toString() ?? path.split('/').last,
      path: path,
      sizeBytes: map['sizeBytes'] is int ? map['sizeBytes'] as int : 0,
      source: map['source']?.toString() ?? '本机',
    );
  }
}
