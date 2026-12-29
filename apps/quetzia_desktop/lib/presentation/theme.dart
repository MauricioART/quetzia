import 'package:material_ui/material_ui.dart';

const ink = Color(0xff102539);
const mint = Color(0xff32dfbc);
const teal = Color(0xff006d65);

ThemeData appearance(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: teal, brightness: brightness)
      .copyWith(
        surface: dark ? const Color(0xff11283b) : Colors.white,
        onSurface: dark ? const Color(0xfff4f8fa) : ink,
        onSurfaceVariant: dark
            ? const Color(0xffb4c8d5)
            : const Color(0xff526579),
        primary: dark ? mint : teal,
        onPrimary: dark ? ink : Colors.white,
        primaryContainer: dark
            ? const Color(0xff133f43)
            : const Color(0xffddf7ee),
        onPrimaryContainer: dark ? mint : teal,
        secondaryContainer: dark ? const Color(0xff17374e) : ink,
        onSecondaryContainer: dark ? const Color(0xfff4f8fa) : Colors.white,
      );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: ThemeData().platform == TargetPlatform.windows
        ? 'Segoe UI'
        : null,
    scaffoldBackgroundColor: dark
        ? const Color(0xff091928)
        : const Color(0xfff6f8f6),
    inputDecorationTheme: InputDecorationThemeData(
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(width: 3, color: scheme.primary),
      ),
    ),
  );
  TextStyle style(double size, double height, {bool bold = false}) => TextStyle(
    fontSize: size,
    height: height / size,
    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    color: scheme.onSurface,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineLarge: style(36, 48, bold: true),
      titleLarge: style(21, 30, bold: true),
      bodyLarge: style(18, 28),
      bodyMedium: style(16, 24),
      bodySmall: style(14, 21).copyWith(color: scheme.onSurfaceVariant),
    ),
  );
}

class ActionButton extends StatefulWidget {
  const ActionButton(
    this.label,
    this.action, {
    super.key,
    this.icon,
    this.primary = false,
    this.selected = false,
    this.focus,
    this.inverse = false,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? action;
  final bool primary, selected, inverse;
  final FocusNode? focus;
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool focused = false;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = widget.inverse
        ? (colors.brightness == Brightness.light ? Colors.white : mint)
        : colors.primary;
    final fill = widget.primary
        ? colors.primary
        : widget.selected
        ? colors.primaryContainer
        : Colors.transparent;
    return Semantics(
      selected: widget.selected ? true : null,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          border: Border.all(
            width: 3,
            color: focused ? foreground : Colors.transparent,
          ),
          borderRadius: BorderRadius.circular(17),
        ),
        child: TextButton(
          focusNode: widget.focus,
          onFocusChange: (v) => setState(() => focused = v),
          onPressed: widget.action,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: fill,
            foregroundColor: widget.primary ? colors.onPrimary : foreground,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 24),
                const SizedBox(width: 10),
              ],
              Flexible(child: Text(widget.label)),
              if (widget.selected) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
