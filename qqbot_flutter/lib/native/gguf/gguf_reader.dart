import 'dart:io';

class GGUFReader {
  GGUFHeader? header;
  List<GGUFTensorInfo>? tensors;
  Map<String, GGUFMetadataValue>? metadata;

  bool read(File file) {
    throw UnsupportedError('本地 GGUF 解析尚未在此 MVP 中启用。');
  }

  int? estimateParameterCount() => null;
}

class GGUFHeader {
  final int version;
  final int tensorCount;
  final int metadataKvCount;

  GGUFHeader({
    required this.version,
    required this.tensorCount,
    required this.metadataKvCount,
  });
}

class GGUFTensorInfo {
  final String name;
  final List<int> dims;
  final String type;
  final int offset;

  int get elementCount => dims.fold(1, (a, b) => a * b);

  GGUFTensorInfo({
    required this.name,
    required this.dims,
    required this.type,
    required this.offset,
  });
}

class GGUFMetadataValue {
  final String key;
  final String valueType;
  final dynamic value;

  GGUFMetadataValue({
    required this.key,
    required this.valueType,
    required this.value,
  });
}

class ModelInfo {
  final String name;
  final int parameterCount;
  final int contextLength;
  final String quantization;

  ModelInfo({
    required this.name,
    required this.parameterCount,
    required this.contextLength,
    required this.quantization,
  });

  factory ModelInfo.unavailable(String filePath) {
    return ModelInfo(
      name: filePath.split(Platform.pathSeparator).last,
      parameterCount: 0,
      contextLength: 0,
      quantization: 'unknown',
    );
  }
}
