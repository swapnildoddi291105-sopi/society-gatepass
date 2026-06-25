import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

enum VisitorType { visitor, delivery, vehicle }

class VisitorTypeSelector extends StatelessWidget {
  final VisitorType selected;
  final ValueChanged<VisitorType> onChanged;

  const VisitorTypeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const _items = [
    (VisitorType.visitor, Icons.person_outline, 'VISITOR'),
    (VisitorType.delivery, Icons.local_shipping_outlined, 'DELIVERY'),
    (VisitorType.vehicle, Icons.directions_car_outlined, 'VEHICLE'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _items.map((item) {
        final (type, icon, label) = item;
        final isSelected = selected == type;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: type != VisitorType.vehicle ? 10 : 0),
            child: GestureDetector(
              onTap: () => onChanged(type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 100,
                decoration: BoxDecoration(
                  gradient: isSelected ? AppColors.primaryGradient : null,
                  color: isSelected ? null : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 1.5 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.18),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 28,
                      color: isSelected ? AppColors.textOnPrimary : AppColors.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.textOnPrimary
                            : AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
