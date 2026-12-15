class DetectionResult {
  final String label;
  final double confidence;
  final String direction;
  const DetectionResult({
    required this.label,
    required this.confidence,
    required this.direction,
  });
  factory DetectionResult.fromJson(
    Map<String, dynamic> json,
  ) {
    return DetectionResult(
      label: json['label']?.toString() ?? 'Unknown',
      confidence:
          (json['confidence'] as num?)?.toDouble() ?? 0.0,
      direction:
          json['direction']?.toString() ?? 'Unknown',
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'confidence': confidence,
      'direction': direction,
    };
  }
}