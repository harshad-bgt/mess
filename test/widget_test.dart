import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:mess/models/app_settings.dart';
import 'package:mess/models/meal.dart';
import 'package:mess/providers/meal_provider.dart';
import 'package:mess/providers/settings_provider.dart';
import 'package:mess/repositories/meal_repository.dart';
import 'package:mess/screens/calendar_screen.dart';
import 'package:mess/screens/history_screen.dart';
import 'package:mess/screens/home_screen.dart';
import 'package:mess/utils/app_theme.dart';

class _InMemoryMealRepository extends MealRepository {
  final Map<String, Meal> _store = {};
  AppSettings _settings = const AppSettings();

  @override
  Future<List<Meal>> getAllMeals() async {
    final list = _store.values.toList()
      ..sort((a, b) => b.mealDate.compareTo(a.mealDate));
    return list;
  }

  @override
  Future<Map<String, Meal>> getMealsMap() async => Map<String, Meal>.from(_store);

  @override
  Future<Meal?> getMealByDate(String dateStr) async => _store[dateStr];

  @override
  Future<List<Meal>> getMealsForMonth(int year, int month) async {
    final prefix = '$year-${month.toString().padLeft(2, '0')}-';
    return _store.values.where((m) => m.mealDate.startsWith(prefix)).toList();
  }

  @override
  Future<void> saveMeal(Meal meal) async {
    _store[meal.mealDate] = meal;
  }

  @override
  Future<void> deleteMeal(String dateStr) async {
    _store.remove(dateStr);
  }

  @override
  Future<void> deleteAllMeals() async {
    _store.clear();
  }

  @override
  Future<AppSettings> getSettings() async => _settings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    _settings = settings;
  }

  @override
  Future<void> resetAllData({bool resetSettings = false}) async {
    _store.clear();
    if (resetSettings) {
      _settings = const AppSettings();
    }
  }
}

void main() {
  group('Model serialization & display formatting tests', () {
    test('Meal and AppSettings serializations with meal types', () {
      const meal = Meal(
        id: 1,
        mealDate: '2026-12-02',
        afternoon: true,
        evening: true,
        afternoonType: MealFoodType.ricePlate,
        eveningType: MealFoodType.other,
        eveningCustomName: 'Dal Khichdi',
      );

      final map = meal.toMap();
      expect(map['meal_date'], '2026-12-02');
      expect(map['afternoon'], 1);
      expect(map['evening'], 1);
      expect(map['afternoon_type'], 'rice_plate');
      expect(map['afternoon_custom_name'], isNull);
      expect(map['evening_type'], 'other');
      expect(map['evening_custom_name'], 'Dal Khichdi');

      final reconstructed = Meal.fromMap(map);
      expect(reconstructed.afternoonType, MealFoodType.ricePlate);
      expect(reconstructed.eveningType, MealFoodType.other);
      expect(reconstructed.eveningCustomName, 'Dal Khichdi');
      expect(reconstructed.dailyTotal, 2);
      expect(reconstructed.formatSessionDisplay(isAfternoon: true), 'Rice Plate');
      expect(
        reconstructed.formatSessionDisplay(isAfternoon: false),
        'Other (Dal Khichdi)',
      );
      expect(MealFoodType.ricePlate.label, 'Rice Plate');
      expect(MealFoodType.ricePlate.label.contains('(Veg)'), isFalse);

      // Historical record with NULL meal type
      const legacyMeal = Meal(
        mealDate: '2026-11-24',
        afternoon: true,
        evening: false,
      );
      expect(
        legacyMeal.formatSessionDisplay(isAfternoon: true),
        'Previously recorded – type not specified',
      );
      expect(legacyMeal.formatSessionDisplay(isAfternoon: false), 'Not marked');

      // Settings round-trip
      const settings = AppSettings(
        id: 1,
        totalMeals: 30,
        amountPaid: 2000.0,
        afternoonReminder: '14:00',
        eveningReminder: '20:00',
        notificationsEnabled: true,
      );

      final settingsMap = settings.toMap();
      final reconstructedSettings = AppSettings.fromMap(settingsMap);
      expect(reconstructedSettings.totalMeals, 30);
      expect(reconstructedSettings.amountPaid, 2000.0);
      expect(reconstructedSettings.costPerMeal, closeTo(66.67, 0.01));
    });
  });

  group('UI Workflow Tests (Selection, Editing, Unchecking, History)', () {
    late _InMemoryMealRepository repository;
    late SettingsProvider settingsProvider;
    late MealProvider mealProvider;

    setUp(() async {
      repository = _InMemoryMealRepository();
      settingsProvider = SettingsProvider(repository: repository);
      mealProvider = MealProvider(repository: repository);
      await settingsProvider.loadSettings();
      await mealProvider.loadMeals(settingsProvider: settingsProvider);
    });

    Widget wrapWithProviders(WidgetTester tester, Widget child) {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      return MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(
            value: settingsProvider,
          ),
          ChangeNotifierProvider<MealProvider>.value(
            value: mealProvider,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: child,
        ),
      );
    }

    testWidgets(
      'Checking meal marks consumed, prompts "What did you eat?", saves, edits, and unchecks cleanly',
      (tester) async {
        final now = DateTime.now();
        final testDate = DateTime(now.year, now.month, 2);
        mealProvider.setSelectedDate(testDate);
        mealProvider.setFocusedDay(testDate);

        await tester.pumpWidget(
          wrapWithProviders(tester, const CalendarScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('No meals recorded'), findsOneWidget);

        // Tap Afternoon checkbox
        final afternoonCheckbox = find.byType(Checkbox).first;
        await tester.ensureVisible(afternoonCheckbox);
        await tester.tap(afternoonCheckbox);
        await tester.pumpAndSettle();

        // Consumed immediately while selection sheet opens
        expect(mealProvider.getMealForDate(testDate)?.afternoon, isTrue);
        expect(find.text('What did you eat?'), findsOneWidget);
        expect(find.text('🍚 Rice Plate'), findsOneWidget);
        expect(find.text('🍳 Anda Bhurji'), findsOneWidget);
        expect(find.text('🍽️ Other'), findsOneWidget);
        expect(find.textContaining('(Veg)'), findsNothing);

        // Select Rice Plate and Save
        await tester.tap(find.text('🍚 Rice Plate'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final afterSave = mealProvider.getMealForDate(testDate);
        expect(afterSave?.afternoon, isTrue);
        expect(afterSave?.afternoonType, MealFoodType.ricePlate);
        expect(
          mealProvider.getCalculationResult(settingsProvider.settings).consumedMeals,
          1,
        );
        expect(find.text('Rice Plate'), findsOneWidget);

        // Mark Evening as Other ("Dal Khichdi")
        final eveningCheckbox = find.byType(Checkbox).last;
        await tester.ensureVisible(eveningCheckbox);
        await tester.tap(eveningCheckbox);
        await tester.pumpAndSettle();
        await tester.tap(find.text('🍽️ Other'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Dal Khichdi');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final afterEvening = mealProvider.getMealForDate(testDate);
        expect(afterEvening?.evening, isTrue);
        expect(afterEvening?.eveningType, MealFoodType.other);
        expect(afterEvening?.eveningCustomName, 'Dal Khichdi');
        expect(
          mealProvider.getCalculationResult(settingsProvider.settings).consumedMeals,
          2,
        );
        expect(find.text('Other (Dal Khichdi)'), findsOneWidget);

        // Edit Afternoon: Rice Plate -> Anda Bhurji (total count stays 2)
        await tester.ensureVisible(find.text('🍚 Rice Plate'));
        await tester.tap(find.text('🍚 Rice Plate'));
        await tester.pumpAndSettle();
        expect(find.text('What did you eat?'), findsOneWidget);
        await tester.tap(find.text('🍳 Anda Bhurji'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final afterEditAfternoon = mealProvider.getMealForDate(testDate);
        expect(afterEditAfternoon?.afternoonType, MealFoodType.andaBhurji);
        expect(
          mealProvider.getCalculationResult(settingsProvider.settings).consumedMeals,
          2,
        );

        // Edit Evening: Other (Dal Khichdi) -> Rice Plate (clears custom name, count stays 2)
        await tester.ensureVisible(find.text('🍽️ Other (Dal Khichdi)'));
        await tester.tap(find.text('🍽️ Other (Dal Khichdi)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('🍚 Rice Plate'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final afterEditEvening = mealProvider.getMealForDate(testDate);
        expect(afterEditEvening?.eveningType, MealFoodType.ricePlate);
        expect(afterEditEvening?.eveningCustomName, isNull);
        expect(
          mealProvider.getCalculationResult(settingsProvider.settings).consumedMeals,
          2,
        );

        // Uncheck Evening checkbox -> must clear type and decrement consumed count to 1
        final uncheckEvening = find.byType(Checkbox).last;
        await tester.ensureVisible(uncheckEvening);
        await tester.tap(uncheckEvening);
        await tester.pumpAndSettle();

        final afterUncheck = mealProvider.getMealForDate(testDate);
        expect(afterUncheck?.evening, isFalse);
        expect(afterUncheck?.eveningType, isNull);
        expect(afterUncheck?.eveningCustomName, isNull);
        expect(
          mealProvider.getCalculationResult(settingsProvider.settings).consumedMeals,
          1,
        );

        // Re-checking Evening asks "What did you eat?" again
        await tester.ensureVisible(find.byType(Checkbox).last);
        await tester.tap(find.byType(Checkbox).last);
        await tester.pumpAndSettle();
        expect(find.text('What did you eat?'), findsOneWidget);
      },
    );

    testWidgets(
      'HistoryScreen renders table columns, meal types, monthly counts, and legacy text',
      (tester) async {
        final now = DateTime.now();
        final currentPrefix =
            '${now.year}-${now.month.toString().padLeft(2, '0')}';

        await repository.saveMeal(
          Meal(
            mealDate: '$currentPrefix-01',
            afternoon: true,
            evening: false,
          ), // legacy unspecified
        );
        await repository.saveMeal(
          Meal(
            mealDate: '$currentPrefix-02',
            afternoon: true,
            evening: true,
            afternoonType: MealFoodType.ricePlate,
            eveningType: MealFoodType.andaBhurji,
          ),
        );
        await repository.saveMeal(
          Meal(
            mealDate: '$currentPrefix-03',
            afternoon: true,
            evening: false,
            afternoonType: MealFoodType.other,
            afternoonCustomName: 'Poha',
          ),
        );

        await mealProvider.loadMeals(settingsProvider: settingsProvider);

        await tester.pumpWidget(
          wrapWithProviders(
            tester,
            HistoryScreen(onNavigateToCalendar: () {}),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Date'), findsOneWidget);
        expect(find.text('Afternoon'), findsWidgets);
        expect(find.text('Evening'), findsWidgets);
        expect(find.text('Total'), findsOneWidget);

        final expectedDate02 = DateFormat('dd MMM').format(
          DateTime(now.year, now.month, 2),
        );
        expect(find.text(expectedDate02), findsOneWidget);
        expect(find.text('Rice Plate'), findsWidgets);
        expect(find.text('Anda Bhurji'), findsWidgets);
        expect(find.text('Other (Poha)'), findsOneWidget);
        expect(find.text('Not marked'), findsWidgets);
        expect(
          find.text('Previously recorded – type not specified'),
          findsOneWidget,
        );
        expect(find.text('4 meals'), findsOneWidget);
        expect(find.text('26 meals'), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen displays meal type breakdown and zero "(Veg)" text',
      (tester) async {
        final now = DateTime.now();
        final dateStr = DateFormat('yyyy-MM-dd').format(now);
        await repository.saveMeal(
          Meal(
            mealDate: dateStr,
            afternoon: true,
            evening: false,
            afternoonType: MealFoodType.ricePlate,
          ),
        );
        await mealProvider.loadMeals(settingsProvider: settingsProvider);

        await tester.pumpWidget(
          wrapWithProviders(
            tester,
            HomeScreen(onNavigateToCalendar: () {}),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Consumed by Meal Type'), findsOneWidget);
        expect(find.text('🍚 Rice Plate'), findsOneWidget);
        expect(find.text('Rice Plate'), findsOneWidget);
        expect(find.textContaining('(Veg)'), findsNothing);
      },
    );
  });
}
