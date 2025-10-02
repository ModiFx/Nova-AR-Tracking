class PoseKeypoint {
  final int id;
  final double x;
  final double y;
  final double confidence;
  final String name;
  
  const PoseKeypoint({
    required this.id,
    required this.x,
    required this.y,
    required this.confidence,
    required this.name,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'x': x,
      'y': y,
      'confidence': confidence,
      'name': name,
    };
  }
  
  factory PoseKeypoint.fromJson(Map<String, dynamic> json) {
    return PoseKeypoint(
      id: json['id'] as int,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
      name: json['name'] as String,
    );
  }
  
  @override
  String toString() {
    return 'PoseKeypoint(id: $id, x: $x, y: $y, confidence: $confidence, name: $name)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is PoseKeypoint &&
        other.id == id &&
        other.x == x &&
        other.y == y &&
        other.confidence == confidence &&
        other.name == name;
  }
  
  @override
  int get hashCode {
    return id.hashCode ^
        x.hashCode ^
        y.hashCode ^
        confidence.hashCode ^
        name.hashCode;
  }
}