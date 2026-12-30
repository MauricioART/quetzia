import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class Brand extends StatelessWidget {
  const Brand({super.key, this.inverse = false});
  final bool inverse;
  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 10,
    children: [
      Icon(
        Icons.spa_rounded,
        size: 32,
        color: inverse ? mint : Theme.of(context).colorScheme.primary,
      ),
      Text(
        'Quetzia',
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: inverse
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ],
  );
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.children, this.inverse = false});
  final List<Widget> children;
  final bool inverse;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: inverse
          ? theme.colorScheme.secondaryContainer
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: DefaultTextStyle(
          style: theme.textTheme.bodyMedium!.copyWith(
            color: inverse
                ? theme.colorScheme.onSecondaryContainer
                : theme.colorScheme.onSurface,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: children,
          ),
        ),
      ),
    );
  }
}

class Notice extends StatelessWidget {
  const Notice(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(message),
    ),
  );
}
