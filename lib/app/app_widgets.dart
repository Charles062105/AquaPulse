import 'package:material_ui/material_ui.dart';

import 'package:aquera/app/app_constants.dart';

class AppColors {
  static const brandPrimary = Color(0xFF007DB8);
  static const brandGradientStart = Color(0xFF006BB6);
  static const brandSecondary = Color(0xFF36BFD2);
  static const pageBackground = Color(0xFFF3FAFD);
  static const cardBorder = Color(0xFFDCEBF2);
  static const inkDark = Color(0xFF17364D);
  static const inkMuted = Color(0xFF61798A);
  static const imageSurface = Color(0xFFE0F3FC);
}

void navigateTopLevelDestination(
  BuildContext context, {
  required List<String> routes,
  required int index,
  required int selectedIndex,
}) {
  if (index == selectedIndex) return;
  if (index == 0) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    return;
  }
  Navigator.of(context)
      .pushNamedAndRemoveUntil(routes[index], (route) => route.isFirst);
}

class AppButtonSpinner extends StatelessWidget {
  final Color? color;

  const AppButtonSpinner({super.key, this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 20,
    height: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: color ?? Theme.of(context).colorScheme.onPrimary,
    ),
  );
}

class AppErrorView extends StatelessWidget {
  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;
  final bool asCard;

  const AppErrorView({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
    this.retryLabel = 'Retry',
    this.icon = Icons.cloud_off_outlined,
    this.asCard = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: colors.error),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (message != null && message!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(retryLabel),
            ),
          ],
        ],
      ),
    );
    if (asCard) return Card(margin: EdgeInsets.zero, child: content);
    return Center(child: content);
  }
}

class AppEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const AppEmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 14), action!],
          ],
        ),
      ),
    );
  }
}

class AppProductImage extends StatelessWidget {
  final String url;
  final String? semanticLabel;
  final double? width;
  final double? height;
  final double borderRadius;
  final double iconSize;

  const AppProductImage({
    super.key,
    required this.url,
    this.semanticLabel,
    this.width,
    this.height,
    this.borderRadius = 10,
    this.iconSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: AppColors.imageSurface,
      child: Center(
        child: Icon(
          Icons.water_drop_outlined,
          color: Theme.of(context).colorScheme.primary,
          size: iconSize,
        ),
      ),
    );
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: url.isEmpty
            ? fallback
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
    if (semanticLabel == null || semanticLabel!.trim().isEmpty) return image;
    return Semantics(image: true, label: semanticLabel, child: image);
  }
}

class AppSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const AppSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.inkDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: 14),
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            children[index],
          ],
        ],
      ),
    ),
  );
}

class AppDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final double labelWidth;
  final FontWeight? valueWeight;

  const AppDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.labelWidth = 110,
    this.valueWeight,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: labelWidth,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.inkMuted),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: valueWeight == null
                ? null
                : TextStyle(fontWeight: valueWeight),
          ),
        ),
      ],
    ),
  );
}

class AppMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  const AppMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.subtitle,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: colors.secondary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.inkDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppStatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const AppStatusBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

class AppAmountRow extends StatelessWidget {
  final String label;
  final num amount;
  final bool bold;
  final Color? color;

  const AppAmountRow({
    super.key,
    required this.label,
    required this.amount,
    this.bold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final style = bold || color != null
        ? TextStyle(fontWeight: bold ? FontWeight.w700 : null, color: color)
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Text(AppConstants.formatMoney(amount), style: style),
        ],
      ),
    );
  }
}
