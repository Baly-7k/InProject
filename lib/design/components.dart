import 'package:material_ui/material_ui.dart';

import 'brand.dart';

class InProjectWordmark extends StatelessWidget {
  const InProjectWordmark({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: const [
        TextSpan(
          text: 'In',
          style: TextStyle(color: InProjectColors.navy),
        ),
        TextSpan(
          text: 'Project',
          style: TextStyle(color: InProjectColors.orange),
        ),
      ],
    ),
    style: TextStyle(fontSize: size, fontWeight: FontWeight.w800),
  );
}

class InProjectSection extends StatelessWidget {
  const InProjectSection({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: const TextStyle(color: InProjectColors.muted),
            ),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

class InProjectStatus extends StatelessWidget {
  const InProjectStatus({
    super.key,
    required this.label,
    this.color = InProjectColors.navy,
  });
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    ),
  );
}
