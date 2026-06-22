class ContactModel {
  String? id;
  String name;
  String value; // phone/email/username
  String platformId;
  String? notes;
  DateTime createdAt;
  DateTime updatedAt;

  ContactModel({
    this.id,
    required this.name,
    required this.value,
    required this.platformId,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory ContactModel.fromMap(Map<String, dynamic> map, String id) {
    return ContactModel(
      id: id,
      name: map['name'] ?? '',
      value: map['value'] ?? '',
      platformId: map['platformId'] ?? '',
      notes: map['notes'],
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
      updatedAt: map['updatedAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'value': value,
      'platformId': platformId,
      'notes': notes,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  ContactModel copyWith({
    String? id,
    String? name,
    String? value,
    String? platformId,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ContactModel(
      id: id ?? this.id,
      name: name ?? this.name,
      value: value ?? this.value,
      platformId: platformId ?? this.platformId,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
