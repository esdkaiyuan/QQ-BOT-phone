class PresetModel {
  final String id;
  final String name;
  final String description;
  final String downloadUrl;
  final int sizeMB;
  final String quantization;
  final int parameterCount;
  final bool recommended;

  const PresetModel({
    required this.id,
    required this.name,
    required this.description,
    required this.downloadUrl,
    required this.sizeMB,
    required this.quantization,
    required this.parameterCount,
    this.recommended = false,
  });

  factory PresetModel.fromJson(Map<String, dynamic> json) => PresetModel(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        downloadUrl: json['downloadUrl'],
        sizeMB: json['sizeMB'],
        quantization: json['quantization'],
        parameterCount: json['parameterCount'],
        recommended: json['recommended'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'downloadUrl': downloadUrl,
        'sizeMB': sizeMB,
        'quantization': quantization,
        'parameterCount': parameterCount,
        'recommended': recommended,
      };
}
