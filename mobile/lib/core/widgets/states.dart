import 'package:flutter/material.dart';

/// Keeps the content centered and readable on wide screens.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Padding of a scroll view so that its content stays centered on wide screens,
/// while the whole width still scrolls.
EdgeInsets pagePadding(double width, {double bottom = 24}) {
  final side = width > 752 ? (width - 720) / 2 : 16.0;
  return EdgeInsets.fromLTRB(side, 12, side, bottom);
}

/// Icon, title and optional action: used for empty lists and errors.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  const MessageView.error(String error, {super.key, this.onAction})
    : icon = Icons.cloud_off,
      title = 'Chargement impossible',
      message = error,
      actionLabel = 'Réessayer';

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, textAlign: TextAlign.center),
            ],
            if (onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(160, 44)),
                onPressed: onAction,
                child: Text(actionLabel ?? 'Réessayer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pulsing placeholder blocks shown during a first load.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.heights = const [140, 72, 72, 72, 72]});

  final List<double> heights;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.35,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: 'Chargement',
      child: FadeTransition(
        opacity: _controller,
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            for (final height in widget.heights)
              Container(
                height: height,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Floating message that replaces the current one.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
