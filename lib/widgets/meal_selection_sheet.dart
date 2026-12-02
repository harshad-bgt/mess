import 'package:flutter/material.dart';
import '../models/meal.dart';
import '../utils/app_colors.dart';
import '../utils/date_utils.dart';
import 'meal_card.dart';

class MealSelectionResult {
  final MealFoodType type;
  final String? customName;

  const MealSelectionResult({
    required this.type,
    this.customName,
  });
}

class MealSelectionSheet extends StatefulWidget {
  final MealType sessionType;
  final DateTime date;
  final MealFoodType? initialType;
  final String? initialCustomName;
  final bool isEditing;

  const MealSelectionSheet({
    super.key,
    required this.sessionType,
    required this.date,
    this.initialType,
    this.initialCustomName,
    this.isEditing = false,
  });

  static Future<MealSelectionResult?> show(
    BuildContext context, {
    required MealType sessionType,
    required DateTime date,
    MealFoodType? initialType,
    String? initialCustomName,
    bool isEditing = false,
  }) {
    return showModalBottomSheet<MealSelectionResult>(
      context: context,
      isScrollControlled: true,
      isDismissible: isEditing,
      enableDrag: isEditing,
      backgroundColor: Colors.transparent,
      builder: (context) => MealSelectionSheet(
        sessionType: sessionType,
        date: date,
        initialType: initialType,
        initialCustomName: initialCustomName,
        isEditing: isEditing,
      ),
    );
  }

  @override
  State<MealSelectionSheet> createState() => _MealSelectionSheetState();
}

class _MealSelectionSheetState extends State<MealSelectionSheet> {
  static const List<String> _otherSuggestions = [
    'Dal Khichdi',
    'Poha',
    'Special Thali',
  ];

  late MealFoodType? _selectedType;
  late final TextEditingController _customNameController;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _customNameController = TextEditingController(
      text: widget.initialCustomName ?? '',
    );
  }

  @override
  void dispose() {
    _customNameController.dispose();
    super.dispose();
  }

  void _onSave() {
    final selected = _selectedType;
    if (selected == null) return;

    final customName = selected == MealFoodType.other
        ? _customNameController.text.trim()
        : null;

    Navigator.of(context).pop(
      MealSelectionResult(
        type: selected,
        customName: (customName == null || customName.isEmpty) ? null : customName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAfternoon = widget.sessionType == MealType.afternoon;
    final String sessionLabel = isAfternoon ? 'Afternoon Meal' : 'Evening Meal';
    final IconData sessionIcon =
        isAfternoon ? Icons.wb_sunny_rounded : Icons.nightlight_round;
    final Color sessionColor =
        isAfternoon ? AppColors.afternoon : AppColors.evening;
    final Color sessionBg =
        isAfternoon ? AppColors.afternoonBg : AppColors.eveningBg;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: widget.isEditing,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Session & date pill
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: sessionBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: sessionColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(sessionIcon, size: 14, color: sessionColor),
                            const SizedBox(width: 6),
                            Text(
                              sessionLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: sessionColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppDateUtils.shortReadableFormat.format(widget.date),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  const Text(
                    'What did you eat?',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.isEditing
                        ? 'Update the meal option for this session'
                        : 'Select one option to record your meal',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Radio group for single meal option selection
                  RadioGroup<MealFoodType>(
                    groupValue: _selectedType,
                    onChanged: (value) {
                      setState(() {
                        _selectedType = value;
                      });
                    },
                    child: Column(
                      children: [
                        _buildOptionTile(
                          option: MealFoodType.ricePlate,
                          subtitle:
                              'Regular mess plate (Sun: Chicken, Wed: Egg)',
                        ),
                        const SizedBox(height: 10),
                        _buildOptionTile(
                          option: MealFoodType.andaBhurji,
                          subtitle: 'Egg bhurji plate',
                        ),
                        const SizedBox(height: 10),
                        _buildOptionTile(
                          option: MealFoodType.other,
                          subtitle: 'Enter an optional custom meal name',
                        ),
                      ],
                    ),
                  ),

                  // Custom meal input when "Other" is selected
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    child: _selectedType == MealFoodType.other
                        ? Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextField(
                                  controller: _customNameController,
                                  textCapitalization: TextCapitalization.words,
                                  maxLength: 40,
                                  decoration: const InputDecoration(
                                    labelText: 'Custom meal name (optional)',
                                    hintText:
                                        'e.g., Dal Khichdi, Poha, Special Thali',
                                    prefixIcon: Icon(
                                      Icons.edit_note_rounded,
                                      color: AppColors.primary,
                                    ),
                                    counterText: '',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: _otherSuggestions.map((suggestion) {
                                    return ActionChip(
                                      label: Text(
                                        suggestion,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      backgroundColor: AppColors.secondaryLight
                                          .withValues(alpha: 0.6),
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _customNameController.text =
                                              suggestion;
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 20),

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(null),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: _selectedType == null ? null : _onSave,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required MealFoodType option,
    required String subtitle,
  }) {
    final bool isSelected = _selectedType == option;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.secondaryLight.withValues(alpha: 0.45)
            : AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: RadioListTile<MealFoodType>(
          value: option,
          selected: isSelected,
          activeColor: AppColors.primary,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            option.displayWithEmoji,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isSelected ? AppColors.primaryDark : AppColors.textDark,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
