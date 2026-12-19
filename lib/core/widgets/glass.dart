import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Frosted-glass surface: blur what's behind, translucent fill, light border.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24,
    this.blur = 18,
    this.tint,
    this.width,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blur;

  /// Optional colored wash on top of the glass.
  final Color? tint;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: (dark ? Colors.black : AppColors.violet).withValues(
              alpha: dark ? 0.35 : 0.10,
            ),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: dark ? 0.12 : 0.70),
                  Colors.white.withValues(alpha: dark ? 0.04 : 0.40),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: dark ? 0.16 : 0.85),
                width: 1.2,
              ),
            ),
            foregroundDecoration: tint == null
                ? null
                : BoxDecoration(
                    borderRadius: radius,
                    color: tint!.withValues(alpha: dark ? 0.12 : 0.08),
                  ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Glass button with press-scale feedback. Pass [gradient] for a
/// tinted "primary" glass look; leave null for a neutral frosted button.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.onPressed,
    this.icon,
    this.label,
    this.gradient,
    this.size = GlassButtonSize.medium,
    this.expand = false,
    this.loading = false,
    this.tooltip,
  }) : assert(icon != null || label != null);

  final VoidCallback? onPressed;
  final IconData? icon;
  final String? label;
  final Gradient? gradient;
  final GlassButtonSize size;
  final bool expand;
  final bool loading;
  final String? tooltip;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

enum GlassButtonSize {
  small(height: 40, iconSize: 18, fontSize: 13, radius: 14),
  medium(height: 48, iconSize: 20, fontSize: 15, radius: 16),
  large(height: 60, iconSize: 24, fontSize: 17, radius: 22);

  const GlassButtonSize({
    required this.height,
    required this.iconSize,
    required this.fontSize,
    required this.radius,
  });

  final double height;
  final double iconSize;
  final double fontSize;
  final double radius;
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _setPressed(bool v) {
    if (_enabled && _pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final s = widget.size;
    final hasGradient = widget.gradient != null;
    final fg = hasGradient ? Colors.white : context.onSurface;
    final radius = BorderRadius.circular(s.radius);
    final iconOnly = widget.label == null;

    Widget content = widget.loading
        ? SizedBox.square(
            dimension: s.iconSize,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null)
                Icon(widget.icon, size: s.iconSize, color: fg),
              if (widget.icon != null && widget.label != null)
                const SizedBox(width: 8),
              if (widget.label != null)
                Text(
                  widget.label!,
                  style: TextStyle(
                    color: fg,
                    fontSize: s.fontSize,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
            ],
          );

    Widget button = AnimatedScale(
      scale: _pressed ? 0.95 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: AnimatedOpacity(
        opacity: _enabled || widget.loading ? 1 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              if (hasGradient)
                BoxShadow(
                  color: widget.gradient!.colors.first.withValues(alpha: 0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                height: s.height,
                width: iconOnly ? s.height : null,
                padding: iconOnly
                    ? EdgeInsets.zero
                    : EdgeInsets.symmetric(horizontal: s.height * 0.42),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: hasGradient
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: widget.gradient!.colors
                              .map((c) => c.withValues(alpha: 0.78))
                              .toList(),
                        )
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: dark ? 0.16 : 0.75),
                            Colors.white.withValues(alpha: dark ? 0.06 : 0.45),
                          ],
                        ),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: hasGradient ? 0.45 : (dark ? 0.2 : 0.9),
                    ),
                    width: 1.2,
                  ),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: radius,
                  // Glossy top highlight.
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [
                      Colors.white.withValues(alpha: hasGradient ? 0.22 : 0.10),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.expand) button = SizedBox(width: double.infinity, child: button);

    button = Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label ?? widget.tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _enabled ? widget.onPressed : null,
        child: button,
      ),
    );

    return widget.tooltip != null
        ? Tooltip(message: widget.tooltip!, child: button)
        : button;
  }
}

/// Glass segmented control (used for theme + tracking-mode pickers).
class GlassSegmented<T> extends StatelessWidget {
  const GlassSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.labelOf,
    this.iconOf,
    this.compact = false,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T) labelOf;
  final IconData Function(T)? iconOf;

  /// Icons only.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(4),
      borderRadius: 18,
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          for (final v in values)
            _wrap(
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(v),
                child: Semantics(
                  selected: v == selected,
                  button: true,
                  label: labelOf(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    height: 38,
                    padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: v == selected ? AppColors.brandGradient : null,
                      boxShadow: v == selected
                          ? [
                              BoxShadow(
                                color: AppColors.violet.withValues(alpha: 0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (iconOf != null)
                          Icon(
                            iconOf!(v),
                            size: 18,
                            color: v == selected ? Colors.white : context.muted,
                          ),
                        if (!compact) ...[
                          if (iconOf != null) const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              labelOf(v),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: v == selected
                                    ? Colors.white
                                    : context.muted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _wrap(Widget child) => compact ? child : Expanded(child: child);
}
