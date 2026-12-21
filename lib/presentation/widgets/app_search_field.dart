import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../utils/theme_manager.dart';

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? AppColors.textPrimaryDark : const Color(0xFF18181B);
    final iconColor = dark ? AppColors.textSecondaryDark : ink;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: dark
          ? const BorderSide(color: AppColors.borderDark, width: .8)
          : BorderSide.none,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.search,
        cursorColor: dark ? theme.colorScheme.primary : ink,
        onChanged: onChanged,
        style: theme.textTheme.bodyMedium?.copyWith(color: ink),
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 1,
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: dark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
          filled: true,
          fillColor: dark
              ? AppColors.getSurfaceVariant(
                  isDark: true, isMonochrome: ThemeManager.isMonochrome)
              : const Color(0xFFECECEF),
          border: shape,
          enabledBorder: shape,
          focusedBorder:
              dark ? theme.inputDecorationTheme.focusedBorder : shape,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          prefixIcon: Icon(CupertinoIcons.search, size: 18, color: iconColor),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip:
                      MaterialLocalizations.of(context).deleteButtonTooltip,
                  icon: Icon(CupertinoIcons.clear_circled_solid,
                      size: 18, color: iconColor),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
      ),
    );
  }
}
