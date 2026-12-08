import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

const mint = Color(0xFF79E8C3);
const coral = Color(0xFFFFAA8E);
const paper = Color(0xFFF0F6F6);
const quiet = Color(0xFFB2C3CA);

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: mint.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: mint.withValues(alpha: .3)),
        ),
        child: const Icon(Icons.eco_outlined, color: mint, size: 24),
      ),
      if (!compact) ...[
        const SizedBox(width: 12),
        const Text(
          'RHIZON',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2,
          ),
        ),
      ],
    ],
  );
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.radius = 24,
    this.minHeight = 0,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double minHeight;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xAA233B48), Color(0xB511232C)],
          ),
          border: Border.all(color: const Color(0x30FFFFFF)),
        ),
        child: child,
      ),
    ),
  );
}

class ResearchBackdrop extends StatelessWidget {
  const ResearchBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        'assets/landscape.jpg',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xE6071420), Color(0xD4102730), Color(0xF007131D)],
          ),
        ),
      ),
      child,
    ],
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    this.color = mint,
    this.icon = Icons.circle,
  });
  final String text;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withValues(alpha: .25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class PortalBackdrop extends StatefulWidget {
  const PortalBackdrop({super.key, required this.child});
  final Widget child;
  @override
  State<PortalBackdrop> createState() => _PortalBackdropState();
}

class _PortalBackdropState extends State<PortalBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 48),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      motion.stop();
    } else {
      motion.repeat();
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Color(0xFF070C12)),
      RepaintBoundary(
        child: AnimatedBuilder(
          animation: motion,
          builder: (_, _) => CustomPaint(painter: _PortalPainter(motion.value)),
        ),
      ),
      widget.child,
    ],
  );
}

class _PortalPainter extends CustomPainter {
  _PortalPainter(this.phase);
  final double phase;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .47);
    final radius = math.max(size.width, size.height) * .64;
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        center,
        radius * .7,
        [const Color(0x244BDAB6), const Color(0x084F8FA9), Colors.transparent],
        [0, .5, 1],
      );
    canvas.drawCircle(center, radius, glow);
    for (var i = 0; i < 8; i++) {
      final r = 210.0 + i * 68;
      final rect = Rect.fromCircle(center: center, radius: r);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = const Color(0x163F5869)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      final start = phase * math.pi * 2 * (i.isEven ? 1 : -1) + i * .75;
      canvas.drawArc(
        rect,
        start,
        .26 + i % 3 * .1,
        false,
        Paint()
          ..color = Color.lerp(
            const Color(0x882DCCB5),
            const Color(0x665678C7),
            i / 8,
          )!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_PortalPainter oldDelegate) => phase != oldDelegate.phase;
}
