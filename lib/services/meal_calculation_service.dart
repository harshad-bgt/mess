import 'dart:math';
import '../models/meal.dart';
import '../models/app_settings.dart';

class MealCalculationResult {
  final int totalPrepaidMeals;
  final int consumedMeals;
  final int remainingMeals;
  final double amountPaid;
  final double costPerMeal;
  final double remainingBalance;
  final double progress; // 0.0 to 1.0
  final int totalAfternoonMeals;
  final int totalEveningMeals;
  final int ricePlateCount;
  final int andaBhurjiCount;
  final int otherMealCount;
  final int unspecifiedMealCount;

  const MealCalculationResult({
    required this.totalPrepaidMeals,
    required this.consumedMeals,
    required this.remainingMeals,
    required this.amountPaid,
    required this.costPerMeal,
    required this.remainingBalance,
    required this.progress,
    required this.totalAfternoonMeals,
    required this.totalEveningMeals,
    this.ricePlateCount = 0,
    this.andaBhurjiCount = 0,
    this.otherMealCount = 0,
    this.unspecifiedMealCount = 0,
  });

  int get progressPercentage => (progress * 100).round();
}

class MonthSummaryResult {
  final int year;
  final int month;
  final int afternoonCount;
  final int eveningCount;
  final int totalConsumed;
  final int overallRemaining;
  final int ricePlateCount;
  final int andaBhurjiCount;
  final int otherMealCount;
  final int unspecifiedMealCount;

  const MonthSummaryResult({
    required this.year,
    required this.month,
    required this.afternoonCount,
    required this.eveningCount,
    required this.totalConsumed,
    required this.overallRemaining,
    this.ricePlateCount = 0,
    this.andaBhurjiCount = 0,
    this.otherMealCount = 0,
    this.unspecifiedMealCount = 0,
  });
}

class _MealCounts {
  int afternoonCount = 0;
  int eveningCount = 0;
  int ricePlateCount = 0;
  int andaBhurjiCount = 0;
  int otherMealCount = 0;
  int unspecifiedMealCount = 0;

  void addType(MealFoodType? type) {
    switch (type) {
      case MealFoodType.ricePlate:
        ricePlateCount++;
      case MealFoodType.andaBhurji:
        andaBhurjiCount++;
      case MealFoodType.other:
        otherMealCount++;
      case null:
        unspecifiedMealCount++;
    }
  }
}

class MealCalculationService {
  static _MealCounts _aggregateCounts(Iterable<Meal> meals) {
    final counts = _MealCounts();
    for (final meal in meals) {
      if (meal.afternoon) {
        counts.afternoonCount++;
        counts.addType(meal.afternoonType);
      }
      if (meal.evening) {
        counts.eveningCount++;
        counts.addType(meal.eveningType);
      }
    }
    return counts;
  }

  /// Calculate comprehensive meal metrics across all meals
  static MealCalculationResult calculate({
    required Iterable<Meal> meals,
    required AppSettings settings,
  }) {
    final counts = _aggregateCounts(meals);

    final int consumed = counts.afternoonCount + counts.eveningCount;
    final int total = settings.totalMeals;
    // Remaining meals must never drop below 0
    final int remaining = max(0, total - consumed);

    final double costPerMeal = settings.costPerMeal;
    final double remainingBalance = remaining * costPerMeal;

    final double progress = total > 0
        ? (consumed / total).clamp(0.0, 1.0)
        : 0.0;

    return MealCalculationResult(
      totalPrepaidMeals: total,
      consumedMeals: consumed,
      remainingMeals: remaining,
      amountPaid: settings.amountPaid,
      costPerMeal: costPerMeal,
      remainingBalance: remainingBalance,
      progress: progress,
      totalAfternoonMeals: counts.afternoonCount,
      totalEveningMeals: counts.eveningCount,
      ricePlateCount: counts.ricePlateCount,
      andaBhurjiCount: counts.andaBhurjiCount,
      otherMealCount: counts.otherMealCount,
      unspecifiedMealCount: counts.unspecifiedMealCount,
    );
  }

  /// Calculate summary for a specific month
  static MonthSummaryResult calculateMonthSummary({
    required Iterable<Meal> mealsInMonth,
    required int year,
    required int month,
    required int overallRemaining,
  }) {
    final counts = _aggregateCounts(mealsInMonth);

    return MonthSummaryResult(
      year: year,
      month: month,
      afternoonCount: counts.afternoonCount,
      eveningCount: counts.eveningCount,
      totalConsumed: counts.afternoonCount + counts.eveningCount,
      overallRemaining: overallRemaining,
      ricePlateCount: counts.ricePlateCount,
      andaBhurjiCount: counts.andaBhurjiCount,
      otherMealCount: counts.otherMealCount,
      unspecifiedMealCount: counts.unspecifiedMealCount,
    );
  }
}
