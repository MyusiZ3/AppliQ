import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../utils/theme_manager.dart';

/// MyDuitGweh's two-speed capsule, sized to the available AppliQ bar.
class LiquidNavBar extends StatefulWidget {
  const LiquidNavBar({
    super.key,
    required this.selected,
    required this.icons,
    required this.labels,
    required this.onSelect,
  }) : assert(icons.length == labels.length && icons.length > 1);

  final int selected;
  final List<IconData> icons;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  @override
  State<LiquidNavBar> createState() => _LiquidNavBarState();
}

class _LiquidNavBarState extends State<LiquidNavBar>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late _Capsule _start;
  late List<double> _startWidths;
  int _transition = 0;

  @override
  void initState() {
    super.initState();
    final slot = widget.selected.toDouble();
    _start = _Capsule(slot, slot);
    _startWidths = List.generate(
        widget.icons.length, (i) => i == widget.selected ? 1.0 : 0.0);
  }

  List<double> _widths(int destination) {
    final progress =
        Curves.easeInOutCubic.transform((_motion.value / .75).clamp(0.0, 1.0));
    return List.generate(
        widget.icons.length,
        (i) =>
            lerpDouble(_startWidths[i], i == destination ? 1 : 0, progress)!);
  }

  @override
  void didUpdateWidget(LiquidNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected == oldWidget.selected) return;
    // Preserve both edges and each tab's current width during a rapid second tap.
    _start = _start.towards(oldWidget.selected, _motion.value);
    _startWidths = _widths(oldWidget.selected);
    final transition = ++_transition;
    _motion.value = 0;

    // Paint the current capsule before starting the clock. Mounting a tab's
    // contents for the first time can take most of the transition's duration.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || transition != _transition) return;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      _motion.duration = Duration(milliseconds: reduceMotion ? 200 : 560);
      _motion.forward();
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mono = ThemeManager.isMonochrome;
    final activeBg = mono ? Colors.white : AppColors.pastelLime;
    final activeFg = mono ? const Color(0xFF18181B) : AppColors.textOnPastel;
    final inactiveFg = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFA1A1AA)
        : const Color(0xFF71717A);
    return LayoutBuilder(builder: (context, box) {
      final step = math.min(48.0, box.maxWidth / (widget.icons.length + 1.2));
      final extra = box.maxWidth - step * widget.icons.length;
      final pillWidth = step + extra - 4;
      final height = math.min(40.0, box.maxHeight);
      return AnimatedBuilder(
        animation: _motion,
        builder: (context, _) {
          final t = _motion.value;
          final shape = _start.towards(widget.selected, t);
          final widths = _widths(widget.selected);
          final left = shape.left * step + 2;
          final right = shape.right * step + 2 + pillWidth;
          final rect = Rect.fromLTRB(left, (box.maxHeight - height) / 2, right,
              (box.maxHeight + height) / 2);
          final wave = math.sin(math.pi * t);
          final reduceMotion = MediaQuery.disableAnimationsOf(context);
          final stretch =
              ((rect.width - pillWidth) / 44 + wave * .4).clamp(0.0, 1.0);
          final pinch = stretch * (reduceMotion ? 4 : 14);
          var offset = 0.0;
          final tabs = <Widget>[];
          for (var i = 0; i < widget.icons.length; i++) {
            final width = step + extra * widths[i];
            final selected = i == widget.selected;
            final reveal = selected
                ? Curves.easeOutCubic
                    .transform(((t - .18) / .65).clamp(0.0, 1.0))
                : _startWidths[i] * (1 - (t / .35).clamp(0.0, 1.0));
            // Travelling over a tab must keep its icon visible without showing
            // that tab's label, even when skipping two destinations.
            final center = offset + width / 2;
            final coverage =
                ((math.min(center - left, right - center) + 6) / 12)
                    .clamp(0.0, 1.0);
            tabs.add(_tab(
                i, width, Color.lerp(inactiveFg, activeFg, coverage)!, reveal));
            offset += width;
          }
          return Stack(alignment: Alignment.center, children: [
            Row(children: [
              for (final share in widths)
                SizedBox(
                  width: step + extra * share,
                  child: Center(
                      child: Container(
                    width: height,
                    height: height,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF27272A)
                            .withValues(alpha: 1 - share)),
                  )),
                ),
            ]),
            Positioned.fill(
                child: IgnorePointer(
                    child: CustomPaint(
              painter: _LiquidPillPainter(rect, pinch, wave, activeBg),
            ))),
            Row(children: tabs),
          ]);
        },
      );
    });
  }

  Widget _tab(int i, double width, Color ink, double reveal) {
    final label = widget.labels[i];
    void select() => widget.onSelect(i);
    return Semantics(
      button: true,
      selected: i == widget.selected,
      label: label,
      onTap: select,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: select,
        child: SizedBox(
            width: width,
            height: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icons[i], size: 22, color: ink),
                if (reveal > 0)
                  Flexible(
                      child: ClipRect(
                          child: Align(
                    widthFactor: reveal,
                    child: Opacity(
                        opacity: reveal,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                      color: ink,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700)),
                        )),
                  ))),
              ],
            )),
      ),
    );
  }
}

// Positions are in tab steps. The two ends travel independently, so the
// trailing edge can catch up after the leading edge has reached its stop.
class _Capsule {
  const _Capsule(this.left, this.right);
  final double left, right;

  _Capsule towards(int index, double t) {
    final target = index.toDouble();
    if (t >= 1) return _Capsule(target, target);
    final movingRight = target >= (left + right) / 2;
    final lead = Curves.easeOutCubic.transform((t / .62).clamp(0.0, 1.0));
    final trail = Curves.easeInOutCubicEmphasized
        .transform(((t - .22) / .78).clamp(0.0, 1.0));
    return _Capsule(
      lerpDouble(left, target, movingRight ? trail : lead)!,
      lerpDouble(right, target, movingRight ? lead : trail)!,
    );
  }
}

class _LiquidPillPainter extends CustomPainter {
  const _LiquidPillPainter(this.rect, this.pinch, this.wave, this.color);
  final Color color;
  final Rect rect;
  final double pinch, wave;

  @override
  void paint(Canvas canvas, Size size) {
    final r = rect.height / 2;
    final x1 = rect.left + r, x2 = rect.right - r;
    final mid = rect.center.dx, y = rect.center.dy;
    final control = (x2 - x1) * .225;
    final top = rect.top, bottom = rect.bottom;
    final path = Path()
      ..moveTo(x1, top)
      ..cubicTo(x1 + control, top, mid - control, top + pinch, mid, top + pinch)
      ..cubicTo(mid + control, top + pinch, x2 - control, top, x2, top)
      ..arcTo(Rect.fromCircle(center: Offset(x2, y), radius: r), -math.pi / 2,
          math.pi, false)
      ..cubicTo(x2 - control, bottom, mid + control, bottom - pinch, mid,
          bottom - pinch)
      ..cubicTo(mid - control, bottom - pinch, x1 + control, bottom, x1, bottom)
      ..arcTo(Rect.fromCircle(center: Offset(x1, y), radius: r), math.pi / 2,
          math.pi, false)
      ..close();
    canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: .16 + wave * .24)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 + wave * 6));
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LiquidPillPainter old) =>
      old.color != color ||
      old.rect != rect ||
      old.pinch != pinch ||
      old.wave != wave;
}
