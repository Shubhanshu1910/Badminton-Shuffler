import 'package:flutter/material.dart';

/// App-wide animation toolkit.
///
/// A small set of reusable, tasteful motion primitives so every screen feels
/// cohesive: entrance fade+slide (optionally staggered), press feedback on
/// tappable surfaces, and smooth page transitions. Everything respects the
/// platform "reduce motion" accessibility setting.

/// Shared motion tokens so timing/curves stay consistent everywhere.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 340);
  static const Duration slow = Duration(milliseconds: 520);

  /// Per-item delay used when staggering a list/column of entrances.
  static const Duration stagger = Duration(milliseconds: 70);

  static const Curve entrance = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutBack;
}

/// Fades and slides its [child] in on first build. Use [delay] to stagger a
/// sequence (e.g. `delay: AppMotion.stagger * index`).
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Vertical offset (logical px) the child travels while fading in.
  final double offsetY;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.medium,
    this.offsetY = 18,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _curved = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.entrance,
  );

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Honour reduced-motion: skip the movement, show content immediately.
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _curved,
      builder: (context, child) {
        return Opacity(
          opacity: _curved.value,
          child: Transform.translate(
            offset: Offset(0, widget.offsetY * (1 - _curved.value)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Wraps a tappable surface with a subtle scale-down on press for tactile
/// feedback. Pass-through [onTap]; keeps the child's own visuals.
class AnimatedTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final BorderRadius? borderRadius;

  const AnimatedTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.borderRadius,
  });

  @override
  State<AnimatedTapScale> createState() => _AnimatedTapScaleState();
}

class _AnimatedTapScaleState extends State<AnimatedTapScale> {
  bool _pressed = false;

  void _set(bool v) {
    if (widget.onTap == null) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: AppMotion.fast,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// A page route with a smooth fade-through + gentle slide/scale transition,
/// nicer than the default platform push. Use in place of MaterialPageRoute.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: AppMotion.medium,
          reverseTransitionDuration: AppMotion.fast,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondary, child) {
            final reduce =
                MediaQuery.maybeOf(context)?.disableAnimations ?? false;
            if (reduce) return child;

            final curved = CurvedAnimation(
              parent: animation,
              curve: AppMotion.entrance,
              reverseCurve: Curves.easeIn,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.035),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// Convenience: wrap children in staggered [FadeSlideIn]s. Drop into any
/// Column/ListView `children:` via the spread operator.
List<Widget> staggeredColumn(
  List<Widget> children, {
  Duration initialDelay = Duration.zero,
  Duration step = AppMotion.stagger,
}) {
  return List.generate(children.length, (i) {
    return FadeSlideIn(
      delay: initialDelay + step * i,
      child: children[i],
    );
  });
}

/// A thin accent line with a soft highlight that flows left↔right forever.
///
/// Implementation is deliberately cheap: a single repeating [AnimationController]
/// shifting a [LinearGradient]'s stops. No canvas, no shaders — just an animated
/// gradient on a 2–3px box, so it holds 60fps identically on Android and iOS.
/// Honours reduce-motion (renders a static line).
class FlowingAccentLine extends StatefulWidget {
  final Color color;
  final double height;
  final Duration period;

  const FlowingAccentLine({
    super.key,
    required this.color,
    this.height = 3,
    this.period = const Duration(seconds: 3),
  });

  @override
  State<FlowingAccentLine> createState() => _FlowingAccentLineState();
}

class _FlowingAccentLineState extends State<FlowingAccentLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.period);

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color.withValues(alpha: 0.25);
    final bright = widget.color;

    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return Container(height: widget.height, color: base);
    }

    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          // Slide a bright band across the line via gradient stops [0..1].
          final t = _c.value;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [base, bright, base],
                stops: [
                  (t - 0.25).clamp(0.0, 1.0),
                  t.clamp(0.0, 1.0),
                  (t + 0.25).clamp(0.0, 1.0),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A shimmering skeleton placeholder — a light band sweeps across a rounded
/// grey box while content loads. Cheap (animated gradient inside a ShaderMask-
/// free clip) and cross-platform. Compose several to mock a list/card.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    BorderRadius? borderRadius,
  }) : borderRadius = borderRadius ?? const BorderRadius.all(Radius.circular(8));

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0),
          borderRadius: borderRadius,
        ),
      ),
    );
  }
}

/// Wraps [child] with a horizontal shimmer sweep. Use around skeleton shapes.
class Shimmer extends StatefulWidget {
  final Widget child;
  final Duration period;

  const Shimmer({
    super.key,
    required this.child,
    this.period = const Duration(milliseconds: 1300),
  });

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.period);

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            // A moving highlight band; -1..2 keeps it fully off-screen at ends.
            final dx = _c.value * 2 - 1;
            return LinearGradient(
              begin: Alignment(dx - 0.3, 0),
              end: Alignment(dx + 0.3, 0),
              colors: const [
                Color(0x00FFFFFF),
                Color(0x66FFFFFF),
                Color(0x00FFFFFF),
              ],
              stops: const [0.35, 0.5, 0.65],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
