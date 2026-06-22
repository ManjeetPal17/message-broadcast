class FeatureModel {
  String? id;
  String name;
  String description;
  String icon;
  bool enabled;
  Map<String, dynamic>? config;
  DateTime createdAt;
  DateTime updatedAt;

  FeatureModel({
    this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.enabled = true,
    this.config,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory FeatureModel.fromMap(Map<String, dynamic> map, String id) {
    return FeatureModel(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      icon: map['icon'] ?? 'star',
      enabled: map['enabled'] ?? true,
      config: map['config'],
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
      updatedAt: map['updatedAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'icon': icon,
      'enabled': enabled,
      'config': config,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  FeatureModel copyWith({
    String? id,
    String? name,
    String? description,
    String? icon,
    bool? enabled,
    Map<String, dynamic>? config,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FeatureModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      enabled: enabled ?? this.enabled,
      config: config ?? this.config,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
