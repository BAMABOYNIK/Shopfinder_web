import 'package:flutter/material.dart';

import '../../../../utils/app_colors.dart';

/// Reusable circular collection selector used by both collection management
/// and the shopkeeper's product list.
class CollectionCircleItem extends StatelessWidget {
  const CollectionCircleItem({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.onLongPress,
    this.icon,
    this.isAdd = false,
    this.size = 58,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final IconData? icon;
  final bool isAdd;
  final double size;

  String get _initial {
    final clean = label.trim();
    return clean.isEmpty ? '?' : clean.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final foreground = selected || isAdd ? AppColors.primary : Colors.black87;

    return SizedBox(
      width: size + 22,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: selected ? AppColors.primary : Colors.black87,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? AppColors.lightPrimary
                      : (isAdd ? Colors.white : Colors.grey.shade100),
                  border: Border.all(
                    color: selected || isAdd
                        ? AppColors.primary
                        : Colors.grey.shade300,
                    width: selected ? 2.5 : 1.4,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(.16),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: icon != null
                    ? Icon(icon, color: foreground, size: size * .43)
                    : Text(
                        _initial,
                        style: TextStyle(
                          color: foreground,
                          fontSize: size * .34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
