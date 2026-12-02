import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../providers/meal_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/meal_card.dart';
import '../widgets/meal_selection_sheet.dart';

class MealWorkflowHelper {
  /// Handles toggling a meal card checkbox:
  /// - Checking marks the meal consumed immediately and prompts for meal type.
  ///   If cancelled without saving, reverts the newly added consumption mark.
  /// - Unchecking immediately marks the meal as not consumed and clears type/custom name.
  static Future<void> handleMealToggle({
    required BuildContext context,
    required DateTime date,
    required MealType sessionType,
    required bool? newValue,
  }) async {
    final mealProvider = context.read<MealProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final bool isAfternoon = sessionType == MealType.afternoon;
    final bool shouldMark = newValue ?? false;

    if (!shouldMark) {
      await mealProvider.unmarkMeal(
        date: date,
        isAfternoon: isAfternoon,
        settingsProvider: settingsProvider,
      );
      return;
    }

    // Step 1: Immediately mark the meal as consumed in SQLite & state.
    await mealProvider.markMealConsumed(
      date: date,
      isAfternoon: isAfternoon,
      settingsProvider: settingsProvider,
    );

    if (!context.mounted) return;

    // Step 2: Immediately show "What did you eat?" selection sheet.
    final result = await MealSelectionSheet.show(
      context,
      sessionType: sessionType,
      date: date,
      isEditing: false,
    );

    if (!context.mounted) return;

    if (result != null) {
      await mealProvider.updateMealType(
        date: date,
        isAfternoon: isAfternoon,
        foodType: result.type,
        customName: result.customName,
        settingsProvider: settingsProvider,
      );
    } else {
      // User cancelled before choosing a meal option; revert newly checked mark.
      await mealProvider.unmarkMeal(
        date: date,
        isAfternoon: isAfternoon,
        settingsProvider: settingsProvider,
      );
    }
  }

  /// Allows editing an already marked meal's type/custom name without changing meal counts.
  static Future<void> handleMealEdit({
    required BuildContext context,
    required DateTime date,
    required MealType sessionType,
    required Meal? existingMeal,
  }) async {
    final bool isAfternoon = sessionType == MealType.afternoon;
    final MealFoodType? initialType =
        isAfternoon ? existingMeal?.afternoonType : existingMeal?.eveningType;
    final String? initialCustomName = isAfternoon
        ? existingMeal?.afternoonCustomName
        : existingMeal?.eveningCustomName;

    final result = await MealSelectionSheet.show(
      context,
      sessionType: sessionType,
      date: date,
      initialType: initialType,
      initialCustomName: initialCustomName,
      isEditing: true,
    );

    if (result != null && context.mounted) {
      final mealProvider = context.read<MealProvider>();
      final settingsProvider = context.read<SettingsProvider>();
      await mealProvider.updateMealType(
        date: date,
        isAfternoon: isAfternoon,
        foodType: result.type,
        customName: result.customName,
        settingsProvider: settingsProvider,
      );
    }
  }
}
