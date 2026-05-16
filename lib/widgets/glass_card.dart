import 'dart:ui';
import 'package:flutter/material.dart';

class GlassCard extends StatefulWidget {
  final Widget child;
  const GlassCard({super.key, required this.child});

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> with SingleTickerProviderStateMixin {
  late AnimationController _beamController;
  double _rotateX = 0;
  double _rotateY = 0;

  @override
  void initState() {
    super.initState();
    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _beamController.dispose();
    super.dispose();
  }

  void _onHover(PointerEvent event) {
    final renderBox = context.findRenderObject() as RenderBox;
    final localPosition = renderBox.globalToLocal(event.position);
    final size = renderBox.size;
    
    setState(() {
      // Sensitivity factor for tilt
      _rotateX = (localPosition.dy - size.height / 2) / size.height * 0.15;
      _rotateY = (localPosition.dx - size.width / 2) / size.width * -0.15;
    });
  }

  void _onExit(PointerEvent event) {
    setState(() {
      _rotateX = 0;
      _rotateY = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: _onHover,
      onExit: _onExit,
      child: AnimatedRotation(
        turns: 0, // We use Transform for more control
        duration: const Duration(milliseconds: 200),
        child: Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // perspective
            ..rotateX(_rotateX)
            ..rotateY(_rotateY),
          alignment: Alignment.center,
          child: Stack(
            children: [
              // Card Glow Shadow
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.03),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),

              // Glass Container
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: widget.child,
                  ),
                ),
              ),

              // Traveling Light Beam
              IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedBuilder(
                    animation: _beamController,
                    builder: (context, child) {
                      return CustomPaint(
                        size: Size.infinite,
                        painter: BorderBeamPainter(progress: _beamController.value),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BorderBeamPainter extends CustomPainter {
  final double progress;
  BorderBeamPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(20));
    
    final paint = Paint()
      ..shader = SweepGradient(
        colors: [
          Colors.transparent,
          Colors.white.withOpacity(0.2),
          Colors.white.withOpacity(0.6),
          Colors.white.withOpacity(0.2),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.5, 0.55, 1.0],
        transform: GradientRotation(progress * 2 * 3.14159),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawRRect(rrect, paint);
    
    // Add corner highlights
    final cornerPaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
      
    // Simplified corner highlights
    canvas.drawCircle(const Offset(0, 0), 2, cornerPaint);
    canvas.drawCircle(Offset(size.width, 0), 2, cornerPaint);
    canvas.drawCircle(Offset(size.width, size.height), 2, cornerPaint);
    canvas.drawCircle(Offset(0, size.height), 2, cornerPaint);
  }

  @override
  bool shouldRepaint(BorderBeamPainter oldDelegate) => oldDelegate.progress != progress;
}
