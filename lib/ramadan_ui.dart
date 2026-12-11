import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'ui.dart';

/// ألوان قسم رمضان (أخضر داكن وذهبي) للوضعين الفاتح والداكن.
class RC {
  final bool dark;
  const RC._(this.dark);
  factory RC.of(BuildContext c) => RC._(Theme.of(c).brightness == Brightness.dark);

  Color get bg => dark ? const Color(0xFF07120D) : const Color(0xFFF6F4EC);
  Color get top => dark ? const Color(0xFF0C2419) : const Color(0xFFE9F0E4);
  Color get card => dark ? const Color(0xFF0F2119) : Colors.white;
  Color get border => kGold.withValues(alpha: dark ? .22 : .42);
  Color get text => dark ? const Color(0xFFEAF2EC) : kInk;
  Color get sub => dark ? const Color(0xFF9DB1A5) : const Color(0xFF5F6F66);
  Color get gold => dark ? kGold : const Color(0xFF8F6A10);
  Color get green => dark ? kGreenLight : kGreen;
  Color get track => dark ? Colors.white.withValues(alpha: .09) : kGreen.withValues(alpha: .11);
}

const kRamadanDeep = Color(0xFF042A20);
const kRamadanMid = Color(0xFF0A4A3A);

/// مسار انتقال ناعم (تلاشٍ مع انزلاق خفيف).
Route<T> rRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, .03), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );

/// ظهور متدرّج: تلاشٍ وصعود خفيف بحسب ترتيب العنصر.
class FadeSlide extends StatelessWidget {
  final int index;
  final Widget child;
  const FadeSlide({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = math.min(index, 8) * 55;
    final total = 420 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (_, v, w) => Opacity(
        opacity: v.clamp(0.0, 1.0).toDouble(),
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: w),
      ),
      child: child,
    );
  }
}

/// هيكل موحّد لكل صفحات رمضان: شريط علوي بخط ذهبي، خلفية متدرجة، وعرض مناسب للشاشات الكبيرة.
class RPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  const RPage({super.key, required this.title, required this.children, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.top,
        foregroundColor: c.text,
        iconTheme: IconThemeData(color: c.gold),
        actionsIconTheme: IconThemeData(color: c.gold),
        title: Text(title, style: TextStyle(color: c.text, fontSize: 18, fontWeight: FontWeight.w800)),
        actions: actions,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.transparent, kGold.withValues(alpha: .7), Colors.transparent]),
            ),
          ),
        ),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.top, c.bg], stops: const [0, .4]),
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [for (var i = 0; i < children.length; i++) FadeSlide(index: i, child: children[i])],
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة رمضان: حدود ذهبية رقيقة وظل ناعم وتأثير ضغط.
class RCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool highlight;
  final Gradient? gradient;
  const RCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.highlight = false, this.gradient});

  @override
  State<RCard> createState() => _RCardState();
}

class _RCardState extends State<RCard> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final r = BorderRadius.circular(22);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? .985 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            gradient: widget.gradient,
            color: widget.gradient == null ? c.card : null,
            borderRadius: r,
            border: Border.all(color: widget.highlight ? kGold.withValues(alpha: .85) : c.border, width: widget.highlight ? 1.4 : 1),
            boxShadow: [
              BoxShadow(
                color: (c.dark ? Colors.black : kGreen).withValues(alpha: c.dark ? .28 : .08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: r,
              splashColor: kGold.withValues(alpha: .16),
              highlightColor: kGold.withValues(alpha: .07),
              onTap: widget.onTap,
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

/// عنوان قسم بشريط ذهبي.
class RSection extends StatelessWidget {
  final String text;
  const RSection(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Row(children: [
        Container(width: 4, height: 20, decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: c.text))),
      ]),
    );
  }
}

/// دائرة صغيرة ذهبية تحمل أيقونة.
class RIconBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  const RIconBadge(this.icon, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: kGold.withValues(alpha: c.dark ? .13 : .16),
        border: Border.all(color: kGold.withValues(alpha: .5)),
      ),
      child: Icon(icon, size: size * .5, color: c.gold),
    );
  }
}

/// حلقة تقدّم ذهبية متحركة.
class RRing extends StatelessWidget {
  final double value, size, stroke;
  final Widget? center;
  const RRing({super.key, required this.value, this.size = 84, this.stroke = 8, this.center});

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final v = value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: v),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (_, t, __) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _RingPainter(t, stroke, c.track), child: Center(child: center)),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value, stroke;
  final Color track;
  _RingPainter(this.value, this.stroke, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [kGold, Color(0xFFF3DDA6), kGold],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value || old.track != track || old.stroke != stroke;
}

/// شريط تقدّم ذهبي ناعم.
class RBar extends StatelessWidget {
  final double value;
  final double height;
  const RBar({super.key, required this.value, this.height = 8});
  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final v = value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: v),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => Stack(children: [
          Container(height: height, color: c.track),
          FractionallySizedBox(
            widthFactor: t,
            child: Container(
              height: height,
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [kGold, Color(0xFFF3DDA6)])),
            ),
          ),
        ]),
      ),
    );
  }
}

/// مسار نجمة ثمانية (زخرفة إسلامية).
Path rStar8(Offset c, double r) {
  final p = Path();
  for (var i = 0; i < 16; i++) {
    final rad = i.isEven ? r : r * .62;
    final a = math.pi / 8 * i - math.pi / 2;
    final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
    if (i == 0) {
      p.moveTo(pt.dx, pt.dy);
    } else {
      p.lineTo(pt.dx, pt.dy);
    }
  }
  return p..close();
}

/// زر ذهبي ثانوي بحدود.
class RGhostButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const RGhostButton({super.key, required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: c.gold),
        label: Text(label, style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(color: kGold.withValues(alpha: .7)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
