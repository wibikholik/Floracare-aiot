import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../helper/app_colors.dart';

/// Kerangka halaman login & register:
/// header hijau (logo, daun, bunga) + panel krem berisi judul, tab, dan form.
class AuthLayout extends StatefulWidget {
  final bool isLogin;
  final String greeting; // teks kecil hijau di atas judul
  final String title; // "Masuk" / "Daftar"
  final String subtitle;
  final VoidCallback onSwitch;
  final Widget child;

  const AuthLayout({
    super.key,
    required this.isLogin,
    required this.greeting,
    required this.title,
    required this.subtitle,
    required this.onSwitch,
    required this.child,
  });

  @override
  State<AuthLayout> createState() => _AuthLayoutState();
}

class _AuthLayoutState extends State<AuthLayout>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: SingleChildScrollView(
          child: Column(
            children: [
              _header(context),
              Transform.translate(
                offset: const Offset(0, -32),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  decoration: const BoxDecoration(
                    color: AppColors.cream,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(widget.greeting,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary)),
                      const SizedBox(height: 2),
                      Text(widget.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink)),
                      const SizedBox(height: 4),
                      Text(widget.subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.muted)),
                      const SizedBox(height: 20),
                      _AuthTabs(
                          isLogin: widget.isLogin, onSwitch: widget.onSwitch),
                      const SizedBox(height: 24),
                      widget.child,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final flower = const SizedBox(
      width: 220,
      height: 220,
      child: CustomPaint(painter: _FlowerPainter()),
    );

    return Container(
      height: 320,
      width: double.infinity,
      color: AppColors.primary,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Lingkaran hijau tua di kiri atas
          Positioned(
            top: -70,
            left: -60,
            child: Container(
              width: 200,
              height: 200,
              decoration: const BoxDecoration(
                  color: AppColors.primaryDark, shape: BoxShape.circle),
            ),
          ),
          // Bunga di kanan atas
          Positioned(
            top: -40,
            right: -60,
            child: Opacity(
              opacity: 0.4,
              child: reduceMotion
                  ? flower
                  : RotationTransition(turns: _spin, child: flower),
            ),
          ),
          // Daun-daun dekorasi
          const Positioned(
              top: 40, left: 16, child: _Leaf(size: 90, angle: -0.52)),
          Positioned(
              top: 170,
              left: 28,
              child: _Leaf(
                  size: 56,
                  angle: 0.7,
                  color: Colors.white.withOpacity(0.14),
                  vein: false)),
          const Positioned(
              top: 200, right: 20, child: _Leaf(size: 70, angle: 2.1)),
          Positioned(
              top: 120,
              right: 110,
              child: _Leaf(
                  size: 40,
                  angle: 0.17,
                  color: Colors.white.withOpacity(0.12),
                  vein: false)),

          // Logo + nama aplikasi
          SafeArea(
            child: Align(
              alignment: const Alignment(0, -0.45),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: CustomPaint(painter: _LogoLeafPainter()),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('FloraCare',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Monitoring & Perawatan Tanaman Hias',
                      style: TextStyle(
                          color: AppColors.primarySoft, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab Masuk | Daftar. Menekan tab lain = pindah halaman.
class _AuthTabs extends StatelessWidget {
  final bool isLogin;
  final VoidCallback onSwitch;
  const _AuthTabs({required this.isLogin, required this.onSwitch});

  Widget _tab(String text, bool active) => Expanded(
        child: GestureDetector(
          onTap: active ? null : onSwitch,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(text,
                style: TextStyle(
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.primary : AppColors.muted,
                )),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: AppColors.field, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [_tab('Masuk', isLogin), _tab('Daftar', !isLogin)]),
    );
  }
}

/// Bentuk daun (dipakai untuk dekorasi & logo).
Path _leafPath(Size s) {
  final w = s.width / 40, h = s.height / 40;
  return Path()
    ..moveTo(4 * w, 36 * h)
    ..cubicTo(4 * w, 16 * h, 16 * w, 4 * h, 36 * w, 4 * h)
    ..cubicTo(36 * w, 24 * h, 24 * w, 36 * h, 4 * w, 36 * h)
    ..close();
}

class _Leaf extends StatelessWidget {
  final double size;
  final double angle;
  final Color color;
  final bool vein;
  const _Leaf({
    required this.size,
    required this.angle,
    this.color = AppColors.primaryLeaf,
    this.vein = true,
  });

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: angle,
        child: CustomPaint(
            size: Size.square(size), painter: _LeafPainter(color, vein)),
      );
}

class _LeafPainter extends CustomPainter {
  final Color color;
  final bool vein;
  const _LeafPainter(this.color, this.vein);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(_leafPath(size), Paint()..color = color);
    if (vein) {
      final w = size.width / 40;
      canvas.drawLine(
        Offset(6 * w, 34 * w),
        Offset(30 * w, 10 * w),
        Paint()
          ..color = AppColors.primary
          ..strokeWidth = 1.5 * w,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LeafPainter old) =>
      old.color != color || old.vein != vein;
}

class _LogoLeafPainter extends CustomPainter {
  const _LogoLeafPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(_leafPath(size), Paint()..color = AppColors.primary);
    final w = size.width / 40;
    final vein = Path()
      ..moveTo(10 * w, 30 * w)
      ..cubicTo(16 * w, 22 * w, 22 * w, 16 * w, 28 * w, 12 * w);
    canvas.drawPath(
      vein,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * w
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bunga 6 kelopak di kanan atas header.
class _FlowerPainter extends CustomPainter {
  const _FlowerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    for (int i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(i * math.pi / 3);
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(0, -r * 0.5), width: r * 0.55, height: r * 0.95),
        Paint()..color = i.isEven ? AppColors.petal : AppColors.petalDeep,
      );
      canvas.restore();
    }
    canvas.drawCircle(c, r * 0.18, Paint()..color = AppColors.pollen);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
