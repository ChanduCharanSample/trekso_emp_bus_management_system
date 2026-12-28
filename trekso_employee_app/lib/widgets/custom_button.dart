import 'package:flutter/material.dart';

/// Reusable primary action button with consistent styling.
///
/// The button uses the global [ElevatedButtonThemeData] from [AppTheme] and
/// supports a configurable [width] (full width by default).
class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.width,
    this.isLoading = false,
  });

  final String text;
  final VoidCallback? onPressed;
  final double? width;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
