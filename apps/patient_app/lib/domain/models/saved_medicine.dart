class SavedMedicine {
  const SavedMedicine({
    required this.id,
    required this.displayName,
    this.strength,
    this.dosageForm,
  });

  final String id;
  final String displayName;
  final String? strength;
  final String? dosageForm;

  Map<String, Object?> toJson() => {
    'id': id,
    'displayName': displayName,
    'strength': strength,
    'dosageForm': dosageForm,
  };

  factory SavedMedicine.fromJson(Map<String, Object?> json) => SavedMedicine(
    id: json['id'] as String,
    displayName: json['displayName'] as String,
    strength: json['strength'] as String?,
    dosageForm: json['dosageForm'] as String?,
  );
}
