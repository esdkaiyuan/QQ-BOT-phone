class TensorInfo {
  final String name;
  final List<int> dims;
  final String type;
  final int offset;
  final int byteSize;

  TensorInfo({
    required this.name,
    required this.dims,
    required this.type,
    required this.offset,
    required this.byteSize,
  });

  String get dimString => dims.map((d) => d.toString()).join(' x ');
  int get elementCount => dims.fold(1, (a, b) => a * b);
  double get sizeMB => byteSize / 1024.0 / 1024.0;
  String get typeName => type;
}
