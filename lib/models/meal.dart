enum MealFoodType {
  ricePlate,
  andaBhurji,
  other;

  String get dbValue {
    switch (this) {
      case MealFoodType.ricePlate:
        return 'rice_plate';
      case MealFoodType.andaBhurji:
        return 'anda_bhurji';
      case MealFoodType.other:
        return 'other';
    }
  }

  String get label {
    switch (this) {
      case MealFoodType.ricePlate:
        return 'Rice Plate';
      case MealFoodType.andaBhurji:
        return 'Anda Bhurji';
      case MealFoodType.other:
        return 'Other';
    }
  }

  String get emoji {
    switch (this) {
      case MealFoodType.ricePlate:
        return '🍚';
      case MealFoodType.andaBhurji:
        return '🍳';
      case MealFoodType.other:
        return '🍽️';
    }
  }

  String get displayWithEmoji => '$emoji $label';

  static MealFoodType? fromDbValue(String? value) {
    if (value == null) return null;
    for (final type in MealFoodType.values) {
      if (type.dbValue == value) return type;
    }
    return null;
  }
}

const Object _unset = Object();

class Meal {
  static const String unspecifiedLegacyLabel =
      'Previously recorded – type not specified';
  static const String notMarkedLabel = 'Not marked';

  final int? id;
  final String mealDate; // 'yyyy-MM-dd'
  final bool afternoon;
  final bool evening;
  final MealFoodType? afternoonType;
  final String? afternoonCustomName;
  final MealFoodType? eveningType;
  final String? eveningCustomName;
  final String? createdAt;
  final String? updatedAt;

  const Meal({
    this.id,
    required this.mealDate,
    this.afternoon = false,
    this.evening = false,
    this.afternoonType,
    this.afternoonCustomName,
    this.eveningType,
    this.eveningCustomName,
    this.createdAt,
    this.updatedAt,
  });

  /// Consumed meals for this day: 0, 1, or 2
  int get dailyTotal => (afternoon ? 1 : 0) + (evening ? 1 : 0);

  bool get hasAnyMeal => afternoon || evening;
  bool get hasBothMeals => afternoon && evening;
  bool get hasOnlyOneMeal => hasAnyMeal && !hasBothMeals;

  /// Human-readable display for a single meal session
  String formatSessionDisplay({
    required bool isAfternoon,
    bool includeEmoji = false,
  }) {
    final bool isMarked = isAfternoon ? afternoon : evening;
    if (!isMarked) return notMarkedLabel;

    final MealFoodType? type = isAfternoon ? afternoonType : eveningType;
    if (type == null) return unspecifiedLegacyLabel;

    final String base = includeEmoji ? type.displayWithEmoji : type.label;
    if (type == MealFoodType.other) {
      final String? rawCustom =
          isAfternoon ? afternoonCustomName : eveningCustomName;
      final String trimmed = rawCustom?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        return '$base ($trimmed)';
      }
    }
    return base;
  }

  Meal copyWith({
    int? id,
    String? mealDate,
    bool? afternoon,
    bool? evening,
    Object? afternoonType = _unset,
    Object? afternoonCustomName = _unset,
    Object? eveningType = _unset,
    Object? eveningCustomName = _unset,
    String? createdAt,
    String? updatedAt,
  }) {
    return Meal(
      id: id ?? this.id,
      mealDate: mealDate ?? this.mealDate,
      afternoon: afternoon ?? this.afternoon,
      evening: evening ?? this.evening,
      afternoonType: identical(afternoonType, _unset)
          ? this.afternoonType
          : afternoonType as MealFoodType?,
      afternoonCustomName: identical(afternoonCustomName, _unset)
          ? this.afternoonCustomName
          : afternoonCustomName as String?,
      eveningType: identical(eveningType, _unset)
          ? this.eveningType
          : eveningType as MealFoodType?,
      eveningCustomName: identical(eveningCustomName, _unset)
          ? this.eveningCustomName
          : eveningCustomName as String?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String? _normalizedCustomName(MealFoodType? type, String? rawName) {
    if (type != MealFoodType.other || rawName == null) return null;
    final trimmed = rawName.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, dynamic> toMap() {
    final normalizedAfternoonCustom =
        afternoon ? _normalizedCustomName(afternoonType, afternoonCustomName) : null;
    final normalizedEveningCustom =
        evening ? _normalizedCustomName(eveningType, eveningCustomName) : null;

    return {
      if (id != null) 'id': id,
      'meal_date': mealDate,
      'afternoon': afternoon ? 1 : 0,
      'evening': evening ? 1 : 0,
      'afternoon_type': afternoon ? afternoonType?.dbValue : null,
      'afternoon_custom_name': normalizedAfternoonCustom,
      'evening_type': evening ? eveningType?.dbValue : null,
      'evening_custom_name': normalizedEveningCustom,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory Meal.fromMap(Map<String, dynamic> map) {
    final isAfternoon = (map['afternoon'] as int? ?? 0) == 1;
    final isEvening = (map['evening'] as int? ?? 0) == 1;

    return Meal(
      id: map['id'] as int?,
      mealDate: map['meal_date'] as String,
      afternoon: isAfternoon,
      evening: isEvening,
      afternoonType: isAfternoon
          ? MealFoodType.fromDbValue(map['afternoon_type'] as String?)
          : null,
      afternoonCustomName:
          isAfternoon ? map['afternoon_custom_name'] as String? : null,
      eveningType: isEvening
          ? MealFoodType.fromDbValue(map['evening_type'] as String?)
          : null,
      eveningCustomName:
          isEvening ? map['evening_custom_name'] as String? : null,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }

  @override
  String toString() {
    return 'Meal(id: $id, mealDate: $mealDate, afternoon: $afternoon ($afternoonType), evening: $evening ($eveningType))';
  }
}
