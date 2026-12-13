import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../theme.dart';

class FillOutlineButton extends StatelessWidget {
  const FillOutlineButton({
    super.key,
    this.isFilled = true,
    required this.press,
    required this.text,
  });

  final bool isFilled;
  final VoidCallback press;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isFilled ? kPrimaryColor : colors.surfaceMuted,
        borderRadius: BorderRadius.circular(kRadiusPill),
        border: Border.all(
          color: isFilled ? kPrimaryColor : colors.border,
        ),
      ),
      child: InkWell(
        onTap: press,
        borderRadius: BorderRadius.circular(kRadiusPill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            text,
            style: TextStyle(
              color: isFilled ? Colors.white : colors.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
