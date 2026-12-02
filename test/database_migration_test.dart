import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mess/database/database_helper.dart';
import 'package:mess/models/app_settings.dart';
import 'package:mess/models/meal.dart';
import 'package:mess/services/meal_calculation_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('SQLite Database v1 -> v2 Migration & Data Preservation', () {
    late Directory tempDir;
    late String dbPath;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('mess_migration_test_');
      dbPath = p.join(tempDir.path, 'mess_tracker.db');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('Preserves all historical v1 meals, settings, and leaves old meal types NULL', () async {
      final factory = databaseFactoryFfi;

      // 1. Create an authentic v1 database with actual historical records
      final v1Db = await factory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE meals (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                meal_date TEXT NOT NULL,
                afternoon INTEGER DEFAULT 0,
                evening INTEGER DEFAULT 0,
                created_at TEXT,
                updated_at TEXT,
                UNIQUE(meal_date)
              )
            ''');
            await db.execute('''
              CREATE TABLE settings (
                id INTEGER PRIMARY KEY,
                total_meals INTEGER DEFAULT 30,
                amount_paid REAL DEFAULT 2000.0,
                afternoon_reminder TEXT DEFAULT '14:00',
                evening_reminder TEXT DEFAULT '20:00',
                notifications_enabled INTEGER DEFAULT 1
              )
            ''');
          },
        ),
      );

      await v1Db.insert('meals', {
        'meal_date': '2026-11-28',
        'afternoon': 1,
        'evening': 1,
        'created_at': '2026-11-28T14:00:00.000',
        'updated_at': '2026-11-28T20:00:00.000',
      });
      await v1Db.insert('meals', {
        'meal_date': '2026-11-29',
        'afternoon': 1,
        'evening': 0,
        'created_at': '2026-11-29T14:05:00.000',
        'updated_at': '2026-11-29T14:05:00.000',
      });
      await v1Db.insert('meals', {
        'meal_date': '2026-11-30',
        'afternoon': 0,
        'evening': 1,
        'created_at': '2026-11-30T20:10:00.000',
        'updated_at': '2026-11-30T20:10:00.000',
      });

      await v1Db.insert('settings', {
        'id': 1,
        'total_meals': 45,
        'amount_paid': 3150.0,
        'afternoon_reminder': '13:30',
        'evening_reminder': '20:30',
        'notifications_enabled': 0,
      });

      await v1Db.close();

      // 2. Open existing database with v2 DatabaseHelper (triggers onUpgrade)
      final helper = DatabaseHelper.withConfig(
        databaseFactory: factory,
        dbPath: dbPath,
      );

      try {
        final upgradedDb = await helper.database;

        // Verify schema includes all 4 new columns
        final tableInfo = await upgradedDb.rawQuery('PRAGMA table_info(meals)');
        final columnNames =
            tableInfo.map((row) => row['name'] as String).toSet();
        expect(
          columnNames,
          containsAll([
            'id',
            'meal_date',
            'afternoon',
            'evening',
            'afternoon_type',
            'afternoon_custom_name',
            'evening_type',
            'evening_custom_name',
            'created_at',
            'updated_at',
          ]),
        );

        // Verify every historical record was retained intact
        final allMeals = await helper.getAllMeals();
        expect(allMeals.length, 3);

        final nov28 = await helper.getMealByDate('2026-11-28');
        expect(nov28, isNotNull);
        expect(nov28!.afternoon, true);
        expect(nov28.evening, true);
        expect(nov28.afternoonType, isNull);
        expect(nov28.afternoonCustomName, isNull);
        expect(nov28.eveningType, isNull);
        expect(nov28.eveningCustomName, isNull);
        expect(nov28.createdAt, '2026-11-28T14:00:00.000');
        expect(
          nov28.formatSessionDisplay(isAfternoon: true),
          'Previously recorded – type not specified',
        );
        expect(
          nov28.formatSessionDisplay(isAfternoon: false),
          'Previously recorded – type not specified',
        );

        final nov29 = await helper.getMealByDate('2026-11-29');
        expect(nov29!.afternoon, true);
        expect(nov29.evening, false);
        expect(nov29.afternoonType, isNull);
        expect(
          nov29.formatSessionDisplay(isAfternoon: false),
          'Not marked',
        );

        final nov30 = await helper.getMealByDate('2026-11-30');
        expect(nov30!.afternoon, false);
        expect(nov30.evening, true);
        expect(nov30.eveningType, isNull);

        // Verify settings were completely preserved
        final settings = await helper.getSettings();
        expect(settings.totalMeals, 45);
        expect(settings.amountPaid, 3150.0);
        expect(settings.afternoonReminder, '13:30');
        expect(settings.eveningReminder, '20:30');
        expect(settings.notificationsEnabled, false);

        // Verify calculations accurately preserve historical consumption counts
        final calc = MealCalculationService.calculate(
          meals: allMeals,
          settings: settings,
        );
        expect(calc.consumedMeals, 4);
        expect(calc.remainingMeals, 41);
        expect(calc.ricePlateCount, 0);
        expect(calc.andaBhurjiCount, 0);
        expect(calc.otherMealCount, 0);
        expect(calc.unspecifiedMealCount, 4);

        // 3. Test post-upgrade mutations alongside historical data
        // Add evening meal type to historical Nov 29 without altering historical afternoon
        await helper.saveMeal(
          nov29.copyWith(
            evening: true,
            eveningType: MealFoodType.andaBhurji,
          ),
        );
        final updatedNov29 = await helper.getMealByDate('2026-11-29');
        expect(updatedNov29!.afternoon, true);
        expect(updatedNov29.afternoonType, isNull); // Still legacy unspecified!
        expect(updatedNov29.evening, true);
        expect(updatedNov29.eveningType, MealFoodType.andaBhurji);

        // Insert a brand-new Dec 02 record with Other custom name & Rice Plate
        await helper.saveMeal(
          const Meal(
            mealDate: '2026-12-02',
            afternoon: true,
            evening: true,
            afternoonType: MealFoodType.other,
            afternoonCustomName: 'Dal Khichdi',
            eveningType: MealFoodType.ricePlate,
          ),
        );

        final dec02 = await helper.getMealByDate('2026-12-02');
        expect(dec02!.afternoonType, MealFoodType.other);
        expect(dec02.afternoonCustomName, 'Dal Khichdi');
        expect(dec02.eveningType, MealFoodType.ricePlate);

        // Edit afternoon meal type from Other -> Anda Bhurji (must clear custom name)
        await helper.saveMeal(
          dec02.copyWith(
            afternoonType: MealFoodType.andaBhurji,
            afternoonCustomName: null,
          ),
        );
        final editedDec02 = await helper.getMealByDate('2026-12-02');
        expect(editedDec02!.afternoonType, MealFoodType.andaBhurji);
        expect(editedDec02.afternoonCustomName, isNull);

        // Uncheck afternoon (must clear its type and keep evening intact)
        await helper.saveMeal(
          editedDec02.copyWith(
            afternoon: false,
            afternoonType: null,
            afternoonCustomName: null,
          ),
        );
        final uncheckedDec02 = await helper.getMealByDate('2026-12-02');
        expect(uncheckedDec02!.afternoon, false);
        expect(uncheckedDec02.afternoonType, isNull);
        expect(uncheckedDec02.evening, true);
        expect(uncheckedDec02.eveningType, MealFoodType.ricePlate);
      } finally {
        await helper.close();
      }
    });

    test('Fresh v2 database creation includes all columns and default settings', () async {
      final freshPath = p.join(tempDir.path, 'fresh_v2.db');
      final helper = DatabaseHelper.withConfig(
        databaseFactory: databaseFactoryFfi,
        dbPath: freshPath,
      );

      try {
        final db = await helper.database;
        final tableInfo = await db.rawQuery('PRAGMA table_info(meals)');
        final cols = tableInfo.map((r) => r['name'] as String).toSet();
        expect(
          cols,
          containsAll([
            'afternoon_type',
            'afternoon_custom_name',
            'evening_type',
            'evening_custom_name',
          ]),
        );

        final settings = await helper.getSettings();
        expect(settings.totalMeals, const AppSettings().totalMeals);
        expect(settings.amountPaid, const AppSettings().amountPaid);
      } finally {
        await helper.close();
      }
    });
  });
}
