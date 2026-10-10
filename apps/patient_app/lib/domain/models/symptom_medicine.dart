enum SymptomCategory {
  pain('통증·해열'),
  respiratory('감기·호흡기'),
  digestive('소화·장'),
  skin('코·피부'),
  other('기타');

  const SymptomCategory(this.label);
  final String label;
  List<SymptomKeyword> get symptoms =>
      SymptomKeyword.values.where((item) => item.category == this).toList(growable: false);
}

enum SymptomKeyword {
  headache('두통', SymptomCategory.pain),
  toothache('치통', SymptomCategory.pain),
  musclePain('근육통', SymptomCategory.pain),
  menstrualPain('생리통', SymptomCategory.pain),
  fever('발열', SymptomCategory.pain),
  heartburn('속쓰림', SymptomCategory.digestive),
  constipation('변비', SymptomCategory.digestive),
  indigestion('소화불량', SymptomCategory.digestive),
  bloating('더부룩함', SymptomCategory.digestive, '복부팽만'),
  diarrhea('설사', SymptomCategory.digestive),
  runnyNose('콧물', SymptomCategory.respiratory),
  congestion('코막힘', SymptomCategory.respiratory),
  cough('기침', SymptomCategory.respiratory),
  phlegm('가래', SymptomCategory.respiratory),
  soreThroat('목 아픔', SymptomCategory.respiratory, '인후통'),
  sneezing('재채기', SymptomCategory.skin),
  itching('가려움', SymptomCategory.skin),
  insectBite('벌레 물림', SymptomCategory.skin),
  motionSickness('멀미', SymptomCategory.other),
  mouthUlcer('구내염', SymptomCategory.other);

  const SymptomKeyword(this.label, this.category, [String? term]) : _term = term;
  final String label;
  final SymptomCategory category;
  final String? _term;
  String get searchTerm => _term ?? label;
}

class SymptomMedicine {
  SymptomMedicine.fromMap(Map<String, dynamic> map)
    : itemSeq = map['itemSeq'] as String,
      name = map['itemName'] as String,
      manufacturer = map['manufacturer'] as String,
      efficacy = map['efficacy'] as String,
      warning = map['warning'] as String,
      precautions = map['precautions'] as String,
      interactions = map['interactions'] as String,
      sideEffects = map['sideEffects'] as String,
      updatedAt = map['updatedAt'] as String,
      imageUrl = map['imageUrl'] as String? ?? '';

  final String imageUrl;

  final String itemSeq, name, manufacturer, efficacy, warning;
  final String precautions, interactions, sideEffects, updatedAt;
}

class SymptomSearchResult {
  SymptomSearchResult.fromMap(Map<String, dynamic> map)
    : fetchedAt = DateTime.parse(map['fetchedAt'] as String),
      items = List.unmodifiable(
        (map['items'] as List).map(
          (item) => SymptomMedicine.fromMap(Map<String, dynamic>.from(item as Map)),
        ),
      );

  final DateTime fetchedAt;
  final List<SymptomMedicine> items;
}
