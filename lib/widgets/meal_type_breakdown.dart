import 'package:flutter/material.dart';
import '../models/meal.dart';
import '../utils/app_colors.dart';

class MealTypeBreakdownRow extends StatelessWidget {
  final int ricePlateCount;
  final int andaBhurjiCount;
  final int otherMealCount;
  final int unspecifiedMealCount;

  const MealTypeBreakdownRow({
    super.key,
    required this.ricePlateCount,
    required this.andaBhurjiCount,
    required this.otherMealCount,
    this.unspecifiedMealCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _MealTypeStatChip(
                emoji: MealFoodType.ricePlate.emoji,
                label: MealFoodType.ricePlate.label,
                count: ricePlateCount,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MealTypeStatChip(
                emoji: MealFoodType.andaBhurji.emoji,
                label: MealFoodType.andaBhurji.label,
                count: andaBhurjiCount,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MealTypeStatChip(
                emoji: MealFoodType.other.emoji,
                label: MealFoodType.other.label,
                count: otherMealCount,
              ),
            ),
          ],
        ),
        if (unspecifiedMealCount > 0) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.warningLight.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              '${Meal.unspecifiedLegacyLabel}: $unspecifiedMealCount',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MealTypeStatChip extends StatelessWidget {
  final String emoji;
  final String label;
  final int count;

  const _MealTypeStatChip({
    required this.emoji,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 14)),
              const Spacer(),
              Text(
                '$count',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
