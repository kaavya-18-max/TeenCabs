import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'chennai_places_data.dart';

// ── BRAND COLORS ──────────────────────────────────────────────
const Color _kGreen = Color(0xFF024425);
const Color _kDarkGreen = Color(0xFF003019);
const Color _kGold = Color(0xFFD4A843);
const Color _kAccentGold = Color(0xFFE1B878);
const Color _kLightGreen = Color(0xFFE8F5E9);
const Color _kMint = Color(0xFFA5D6A7);

// ── VEHICLE ILLUSTRATIONS (CAR, AUTO, BIKE) ───────────────────

class VehicleIllustration extends StatelessWidget {
  final String vehicleType; // 'Car', 'Auto', 'Bike'
  final double size;

  const VehicleIllustration({
    super.key,
    required this.vehicleType,
    this.size = 56,
  });

  String get _assetPath {
    switch (vehicleType) {
      case 'Auto':
        return 'assets/images/vehicle_auto.jpg';
      case 'Bike':
        return 'assets/images/vehicle_bike.jpg';
      case 'Car':
      default:
        return 'assets/images/vehicle_car.jpg';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          _assetPath,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => CustomPaint(
            size: Size(size, size * 0.72),
            painter: _VehiclePainter(vehicleType),
          ),
        ),
      ),
    );
  }
}

class _VehiclePainter extends CustomPainter {
  final String type;
  _VehiclePainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle ground shadow
    final shadowPaint = Paint()..color = _kGreen.withValues(alpha: 0.10);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.88), width: w * 0.82, height: h * 0.14),
      shadowPaint,
    );

    if (type == 'Car') {
      _drawCar(canvas, w, h);
    } else if (type == 'Auto') {
      _drawAuto(canvas, w, h);
    } else {
      _drawBike(canvas, w, h);
    }
  }

  void _drawCar(Canvas canvas, double w, double h) {
    // Car cabin
    final cabinPath = Path()
      ..moveTo(w * 0.22, h * 0.48)
      ..lineTo(w * 0.34, h * 0.22)
      ..lineTo(w * 0.66, h * 0.22)
      ..lineTo(w * 0.78, h * 0.48)
      ..close();
    canvas.drawPath(cabinPath, Paint()..color = _kGreen);

    // Windows
    final winPaint = Paint()..color = _kLightGreen;
    final leftWin = Path()
      ..moveTo(w * 0.27, h * 0.46)
      ..lineTo(w * 0.36, h * 0.27)
      ..lineTo(w * 0.49, h * 0.27)
      ..lineTo(w * 0.49, h * 0.46)
      ..close();
    final rightWin = Path()
      ..moveTo(w * 0.52, h * 0.46)
      ..lineTo(w * 0.52, h * 0.27)
      ..lineTo(w * 0.64, h * 0.27)
      ..lineTo(w * 0.73, h * 0.46)
      ..close();
    canvas.drawPath(leftWin, winPaint);
    canvas.drawPath(rightWin, winPaint);

    // Car body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.46, w * 0.80, h * 0.27),
      Radius.circular(h * 0.12),
    );
    canvas.drawRRect(bodyRect, Paint()..color = _kDarkGreen);

    // Gold trim stripe
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.57, w * 0.72, h * 0.045),
        const Radius.circular(2),
      ),
      Paint()..color = _kGold,
    );

    // Headlight
    canvas.drawCircle(Offset(w * 0.86, h * 0.54), h * 0.045, Paint()..color = _kAccentGold);

    // Wheels
    _drawWheel(canvas, Offset(w * 0.28, h * 0.74), h * 0.12);
    _drawWheel(canvas, Offset(w * 0.72, h * 0.74), h * 0.12);
  }

  void _drawAuto(Canvas canvas, double w, double h) {
    // Auto canopy (gold & green classic Chennai auto aesthetic)
    final canopyPath = Path()
      ..moveTo(w * 0.20, h * 0.48)
      ..quadraticBezierTo(w * 0.20, h * 0.16, w * 0.48, h * 0.16)
      ..lineTo(w * 0.72, h * 0.18)
      ..lineTo(w * 0.78, h * 0.48)
      ..close();
    canvas.drawPath(canopyPath, Paint()..color = _kGold);

    // Windshield / side opening
    final opening = Path()
      ..moveTo(w * 0.26, h * 0.46)
      ..quadraticBezierTo(w * 0.28, h * 0.24, w * 0.46, h * 0.24)
      ..lineTo(w * 0.46, h * 0.46)
      ..close();
    canvas.drawPath(opening, Paint()..color = _kLightGreen);

    final passengerOpening = Path()
      ..moveTo(w * 0.50, h * 0.46)
      ..lineTo(w * 0.50, h * 0.24)
      ..lineTo(w * 0.69, h * 0.25)
      ..lineTo(w * 0.73, h * 0.46)
      ..close();
    canvas.drawPath(passengerOpening, Paint()..color = Colors.white.withValues(alpha: 0.85));

    // Lower chassis in deep green
    final chassis = Path()
      ..moveTo(w * 0.14, h * 0.68)
      ..lineTo(w * 0.18, h * 0.46)
      ..lineTo(w * 0.80, h * 0.46)
      ..lineTo(w * 0.84, h * 0.68)
      ..close();
    canvas.drawPath(chassis, Paint()..color = _kGreen);

    // Front mudguard & headlight
    canvas.drawCircle(Offset(w * 0.18, h * 0.54), h * 0.045, Paint()..color = _kAccentGold);

    // Three-wheeler wheels (front & rear)
    _drawWheel(canvas, Offset(w * 0.24, h * 0.74), h * 0.11);
    _drawWheel(canvas, Offset(w * 0.72, h * 0.74), h * 0.11);
  }

  void _drawBike(Canvas canvas, double w, double h) {
    // Wheels
    _drawWheel(canvas, Offset(w * 0.25, h * 0.72), h * 0.13);
    _drawWheel(canvas, Offset(w * 0.75, h * 0.72), h * 0.13);

    final framePaint = Paint()
      ..color = _kGreen
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Frame
    final frame = Path()
      ..moveTo(w * 0.25, h * 0.72)
      ..lineTo(w * 0.45, h * 0.48)
      ..lineTo(w * 0.68, h * 0.46)
      ..lineTo(w * 0.75, h * 0.72)
      ..moveTo(w * 0.64, h * 0.30)
      ..lineTo(w * 0.75, h * 0.72);
    canvas.drawPath(frame, framePaint);

    // Fuel tank / body accent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.46, h * 0.40, w * 0.20, h * 0.11),
        const Radius.circular(6),
      ),
      Paint()..color = _kGold,
    );

    // Seat
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.44, w * 0.19, h * 0.08),
        const Radius.circular(4),
      ),
      Paint()..color = _kDarkGreen,
    );

    // Handlebar & headlight
    canvas.drawLine(
      Offset(w * 0.58, h * 0.28),
      Offset(w * 0.67, h * 0.30),
      framePaint,
    );
    canvas.drawCircle(Offset(w * 0.73, h * 0.37), h * 0.045, Paint()..color = _kAccentGold);
  }

  void _drawWheel(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF142018));
    canvas.drawCircle(center, radius * 0.45, Paint()..color = _kAccentGold);
  }

  @override
  bool shouldRepaint(covariant _VehiclePainter oldDelegate) => oldDelegate.type != type;
}

// ── FEATURE ILLUSTRATIONS (BUDDYGO, ATTI, VIBE ROUTES) ────────

enum FeatureIllustrationType { buddyGo, atti, vibeRoutes }

class FeatureIllustration extends StatelessWidget {
  final FeatureIllustrationType type;
  final double size;

  const FeatureIllustration({
    super.key,
    required this.type,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FeaturePainter(type),
    );
  }
}

class _FeaturePainter extends CustomPainter {
  final FeatureIllustrationType type;
  _FeaturePainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (type == FeatureIllustrationType.buddyGo) {
      // Soft badge circle
      canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.44, Paint()..color = _kLightGreen);
      // Two stylized teen silhouettes side by side
      _drawPerson(canvas, Offset(w * 0.37, h * 0.46), w * 0.11, _kGreen);
      _drawPerson(canvas, Offset(w * 0.63, h * 0.46), w * 0.11, _kGold);
      // Connecting arc
      final arcPaint = Paint()
        ..color = _kDarkGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.32), width: w * 0.30, height: h * 0.18),
        math.pi * 1.15,
        math.pi * 0.7,
        false,
        arcPaint,
      );
    } else if (type == FeatureIllustrationType.atti) {
      canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.44, Paint()..color = const Color(0xFFFFF8E7));
      // Three overlapping squad nodes
      _drawPerson(canvas, Offset(w * 0.30, h * 0.50), w * 0.085, _kGreen);
      _drawPerson(canvas, Offset(w * 0.70, h * 0.50), w * 0.085, _kGreen);
      _drawPerson(canvas, Offset(w * 0.50, h * 0.40), w * 0.105, _kGold);
    } else {
      canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.44, Paint()..color = _kLightGreen);
      // Winding scenic route ribbon
      final roadPaint = Paint()
        ..color = _kGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round;
      final path = Path()
        ..moveTo(w * 0.25, h * 0.72)
        ..cubicTo(w * 0.28, h * 0.52, w * 0.72, h * 0.54, w * 0.68, h * 0.30);
      canvas.drawPath(path, roadPaint);
      // Start & end pins
      canvas.drawCircle(Offset(w * 0.25, h * 0.72), w * 0.065, Paint()..color = _kDarkGreen);
      canvas.drawCircle(Offset(w * 0.68, h * 0.30), w * 0.085, Paint()..color = _kGold);
      canvas.drawCircle(Offset(w * 0.68, h * 0.30), w * 0.035, Paint()..color = Colors.white);
    }
  }

  void _drawPerson(Canvas canvas, Offset center, double r, Color color) {
    canvas.drawCircle(Offset(center.dx, center.dy - r * 1.1), r * 0.75, Paint()..color = color);
    final shoulders = Path()
      ..moveTo(center.dx - r * 1.35, center.dy + r * 1.45)
      ..quadraticBezierTo(center.dx, center.dy - r * 0.15, center.dx + r * 1.35, center.dy + r * 1.45)
      ..close();
    canvas.drawPath(shoulders, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _FeaturePainter oldDelegate) => oldDelegate.type != type;
}

// ── CHENNAI LANDMARK ILLUSTRATIONS ────────────────────────────

class ChennaiPlaceIllustration extends StatelessWidget {
  final PlaceIllustrationType type;
  final double height;
  final double width;

  const ChennaiPlaceIllustration({
    super.key,
    required this.type,
    this.height = 120,
    this.width = double.infinity,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _PlacePainter(type),
      ),
    );
  }
}

class _PlacePainter extends CustomPainter {
  final PlaceIllustrationType type;
  _PlacePainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sky gradient background tuned to TeenCabs green/gold/cream aesthetic
    final skyGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: _skyColors(type),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..shader = skyGrad.createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Decorative sun / moon orb
    canvas.drawCircle(
      Offset(w * 0.80, h * 0.25),
      h * 0.14,
      Paint()..color = _kAccentGold.withValues(alpha: 0.45),
    );

    switch (type) {
      case PlaceIllustrationType.marinaBeach:
        _drawMarina(canvas, w, h);
        break;
      case PlaceIllustrationType.besantNagar:
        _drawBesantNagar(canvas, w, h);
        break;
      case PlaceIllustrationType.kapaleeshwarar:
        _drawTemple(canvas, w, h);
        break;
      case PlaceIllustrationType.semmozhiPoonga:
        _drawBotanical(canvas, w, h);
        break;
      case PlaceIllustrationType.phoenixMall:
        _drawMall(canvas, w, h);
        break;
      case PlaceIllustrationType.guindyPark:
        _drawForest(canvas, w, h);
        break;
      case PlaceIllustrationType.dakshinachitra:
        _drawHeritageHome(canvas, w, h);
        break;
    }
  }

  List<Color> _skyColors(PlaceIllustrationType t) {
    switch (t) {
      case PlaceIllustrationType.marinaBeach:
      case PlaceIllustrationType.besantNagar:
        return [const Color(0xFF024425), const Color(0xFF0A683B)];
      case PlaceIllustrationType.kapaleeshwarar:
      case PlaceIllustrationType.dakshinachitra:
        return [const Color(0xFF003019), const Color(0xFF1B5E20)];
      case PlaceIllustrationType.semmozhiPoonga:
      case PlaceIllustrationType.guindyPark:
        return [const Color(0xFF0B4F2E), const Color(0xFF2E7D32)];
      case PlaceIllustrationType.phoenixMall:
        return [const Color(0xFF003019), const Color(0xFF024425)];
    }
  }

  void _drawMarina(Canvas canvas, double w, double h) {
    // Ocean waves
    final wavePath = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.25, h * 0.64, w * 0.5, h * 0.72)
      ..quadraticBezierTo(w * 0.75, h * 0.80, w, h * 0.72)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wavePath, Paint()..color = _kAccentGold.withValues(alpha: 0.28));

    // Sand strip
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.82, w, h * 0.18),
      Paint()..color = _kGold.withValues(alpha: 0.45),
    );

    // Marina Lighthouse tower
    final tower = Path()
      ..moveTo(w * 0.22, h * 0.82)
      ..lineTo(w * 0.25, h * 0.24)
      ..lineTo(w * 0.31, h * 0.24)
      ..lineTo(w * 0.34, h * 0.82)
      ..close();
    canvas.drawPath(tower, Paint()..color = Colors.white.withValues(alpha: 0.92));

    // Lighthouse beacon
    canvas.drawRect(
      Rect.fromLTWH(w * 0.245, h * 0.17, w * 0.07, h * 0.07),
      Paint()..color = _kGold,
    );
    final beam = Path()
      ..moveTo(w * 0.315, h * 0.20)
      ..lineTo(w * 0.70, h * 0.10)
      ..lineTo(w * 0.70, h * 0.32)
      ..close();
    canvas.drawPath(beam, Paint()..color = _kAccentGold.withValues(alpha: 0.20));
  }

  void _drawBesantNagar(Canvas canvas, double w, double h) {
    // Sea horizon
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.72, w, h * 0.28),
      Paint()..color = _kAccentGold.withValues(alpha: 0.26),
    );

    // Karl Schmidt Memorial arch
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.36, h * 0.32, w * 0.28, h * 0.46),
        topLeft: const Radius.circular(24),
        topRight: const Radius.circular(24),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.90),
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.43, h * 0.48, w * 0.14, h * 0.30),
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(14),
      ),
      Paint()..color = _kDarkGreen,
    );

    // Palm fronds on left
    final trunk = Paint()
      ..color = _kGold
      ..strokeWidth = 3;
    canvas.drawLine(Offset(w * 0.16, h * 0.84), Offset(w * 0.19, h * 0.44), trunk);
    canvas.drawCircle(Offset(w * 0.19, h * 0.42), h * 0.10, Paint()..color = _kMint.withValues(alpha: 0.65));
  }

  void _drawTemple(Canvas canvas, double w, double h) {
    // Temple Tank foreground
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.78, w, h * 0.22),
      Paint()..color = _kAccentGold.withValues(alpha: 0.22),
    );

    // Stepped Gopuram
    final tiers = 5;
    for (int i = 0; i < tiers; i++) {
      final tierWidth = w * (0.44 - i * 0.065);
      final tierHeight = h * 0.105;
      final top = h * 0.68 - i * tierHeight;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.5, top + tierHeight / 2), width: tierWidth, height: tierHeight - 2),
          const Radius.circular(3),
        ),
        Paint()..color = i.isEven ? _kGold : _kAccentGold,
      );
    }
    // Kalasam finials
    for (int k = -1; k <= 1; k++) {
      canvas.drawCircle(
        Offset(w * 0.5 + k * w * 0.04, h * 0.14),
        3,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawBotanical(Canvas canvas, double w, double h) {
    // Rolling garden hills
    final hill1 = Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * 0.3, h * 0.52, w * 0.65, h)
      ..close();
    final hill2 = Path()
      ..moveTo(w * 0.35, h)
      ..quadraticBezierTo(w * 0.72, h * 0.56, w, h * 0.85)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(hill1, Paint()..color = _kMint.withValues(alpha: 0.35));
    canvas.drawPath(hill2, Paint()..color = _kGold.withValues(alpha: 0.35));

    // Botanical arch
    final archPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.74), width: w * 0.38, height: h * 0.70),
      math.pi,
      math.pi,
      false,
      archPaint,
    );
  }

  void _drawMall(Canvas canvas, double w, double h) {
    // Sleek geometric mall blocks
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.15, h * 0.36, w * 0.30, h * 0.54), const Radius.circular(6)),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.40, h * 0.24, w * 0.42, h * 0.66), const Radius.circular(8)),
      Paint()..color = Colors.white.withValues(alpha: 0.90),
    );
    // Gold glass atrium band
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.42, w * 0.34, h * 0.10),
      Paint()..color = _kGold,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.58, w * 0.34, h * 0.10),
      Paint()..color = _kGreen.withValues(alpha: 0.35),
    );
  }

  void _drawForest(Canvas canvas, double w, double h) {
    // Ground
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.76, w, h * 0.24),
      Paint()..color = _kGold.withValues(alpha: 0.30),
    );
    // Layered trees
    _drawTree(canvas, Offset(w * 0.24, h * 0.76), h * 0.44, _kMint.withValues(alpha: 0.70));
    _drawTree(canvas, Offset(w * 0.50, h * 0.76), h * 0.54, Colors.white.withValues(alpha: 0.85));
    _drawTree(canvas, Offset(w * 0.74, h * 0.76), h * 0.40, _kAccentGold.withValues(alpha: 0.85));
  }

  void _drawTree(Canvas canvas, Offset base, double height, Color canopyColor) {
    canvas.drawLine(
      base,
      Offset(base.dx, base.dy - height * 0.45),
      Paint()
        ..color = _kGold
        ..strokeWidth = 3,
    );
    canvas.drawCircle(Offset(base.dx, base.dy - height * 0.58), height * 0.28, Paint()..color = canopyColor);
  }

  void _drawHeritageHome(Canvas canvas, double w, double h) {
    // Terracotta sloped roof
    final roof = Path()
      ..moveTo(w * 0.20, h * 0.50)
      ..lineTo(w * 0.50, h * 0.24)
      ..lineTo(w * 0.80, h * 0.50)
      ..close();
    canvas.drawPath(roof, Paint()..color = _kGold);

    // Heritage walls & veranda pillars
    canvas.drawRect(
      Rect.fromLTWH(w * 0.26, h * 0.50, w * 0.48, h * 0.32),
      Paint()..color = Colors.white.withValues(alpha: 0.90),
    );
    final pillarPaint = Paint()..color = _kGreen;
    for (final px in [0.33, 0.44, 0.56, 0.67]) {
      canvas.drawRect(Rect.fromLTWH(w * px - 2, h * 0.52, 4, h * 0.30), pillarPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PlacePainter oldDelegate) => oldDelegate.type != type;
}
