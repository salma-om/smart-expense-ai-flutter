import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

const ink = AppColors.ink;
const blue = AppColors.blue;
const line = AppColors.line;
const muted = AppColors.muted;
const fieldLine = Color(0xffdce3f0);
const red = AppColors.red;

TextStyle uiText(
  double size, {
  Color color = ink,
  FontWeight weight = FontWeight.w400,
  double height = 1.5,
  double spacing = 0,
}) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: height,
  letterSpacing: spacing,
  leadingDistribution: TextLeadingDistribution.even,
);

final sectionTitle = uiText(16, weight: FontWeight.bold, spacing: -.3);
final hintStyle = uiText(11, color: muted, height: 1.7);
final fieldStyle = uiText(12);
final fieldRadius = BorderRadius.circular(11);

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, this.child, {super.key});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: uiText(11, weight: FontWeight.w600)),
      const SizedBox(height: 6),
      Semantics(label: label, child: child),
    ],
  );
}

class SettingsInput extends StatelessWidget {
  const SettingsInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSubmit,
    this.enabled = true,
    this.amount = false,
    this.autofocus = false,
  });
  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmit;
  final bool enabled;
  final bool amount;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    autofocus: autofocus,
    style: fieldStyle,
    keyboardType: amount
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    maxLength: amount ? null : 60,
    textInputAction: TextInputAction.done,
    onSubmitted: (_) => onSubmit(),
    cursorColor: blue,
    decoration: InputDecoration(
      counterText: '',
      visualDensity: VisualDensity.standard,
      isDense: true,
      hintText: hint,
      hintStyle: uiText(12, color: muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      enabledBorder: OutlineInputBorder(
        gapPadding: 0,
        borderRadius: fieldRadius,
        borderSide: const BorderSide(color: fieldLine),
      ),
      focusedBorder: OutlineInputBorder(
        gapPadding: 0,
        borderRadius: fieldRadius,
        borderSide: const BorderSide(color: Color(0xff7e9cff), width: 2),
      ),
    ),
  );
}

class SettingsButton extends StatelessWidget {
  const SettingsButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = false,
    this.small = false,
    this.danger = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool small;
  final bool danger;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? red
        : primary
        ? Colors.white
        : ink;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        backgroundColor: danger
            ? const Color(0xfffff4f6)
            : primary
            ? blue
            : Colors.white,
        side: BorderSide(
          color: danger
              ? const Color(0xfff1d8df)
              : primary
              ? blue
              : fieldLine,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(small ? 9 : 12),
        ),
        minimumSize: Size(0, small ? 34 : 44),
        padding: EdgeInsets.symmetric(
          horizontal: small ? 11 : 15,
          vertical: small ? 7 : 12,
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        textStyle: uiText(small ? 11 : 12, weight: FontWeight.bold),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 7)],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

class SettingsError extends StatelessWidget {
  const SettingsError(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Semantics(
            liveRegion: true,
            child: Text(message!, style: uiText(11, color: red, height: 1.6)),
          ),
        );
}

Future<T?> settingsDialog<T>(BuildContext context, WidgetBuilder builder) =>
    showDialog<T>(
      context: context,
      barrierColor: const Color(0x70152d4c),
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 380),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Builder(builder: builder),
        ),
      ),
    );

void showSettingsMessage(BuildContext context, String text) {
  FocusScope.of(context).unfocus();
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 3200),
        backgroundColor: ink,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.fromLTRB(22, 0, 22, 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        content: Text(text, style: uiText(12, color: Colors.white)),
      ),
    );
}
