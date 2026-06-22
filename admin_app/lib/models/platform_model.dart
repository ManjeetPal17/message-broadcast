class PlatformModel {
  String? id;
  String name;
  String icon;
  String color;
  String contactType; // 'phone', 'email', 'username'
  bool enabled;
  Map<String, dynamic>? config;
  DateTime createdAt;
  DateTime updatedAt;

  PlatformModel({
    this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.contactType,
    this.enabled = true,
    this.config,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory PlatformModel.fromMap(Map<String, dynamic> map, String id) {
    return PlatformModel(
      id: id,
      name: map['name'] ?? '',
      icon: map['icon'] ?? 'share',
      color: map['color'] ?? '#000000',
      contactType: map['contactType'] ?? 'phone',
      enabled: map['enabled'] ?? true,
      config: map['config'],
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
      updatedAt: map['updatedAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'icon': icon,
      'color': color,
      'contactType': contactType,
      'enabled': enabled,
      'config': config,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  PlatformModel copyWith({
    String? id,
    String? name,
    String? icon,
    String? color,
    String? contactType,
    bool? enabled,
    Map<String, dynamic>? config,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PlatformModel(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      contactType: contactType ?? this.contactType,
      enabled: enabled ?? this.enabled,
      config: config ?? this.config,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
