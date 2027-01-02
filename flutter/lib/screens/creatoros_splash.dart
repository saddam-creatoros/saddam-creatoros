import 'package:flutter/material.dart';
import '../design/creatoros_design_system.dart';
import 'auth_gate_v59.dart';

class CreatorOSSplash extends StatefulWidget {
  const CreatorOSSplash({super.key});

  @override
  State<CreatorOSSplash> createState() => _CreatorOSSplashState();
}

class _CreatorOSSplashState extends State<CreatorOSSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _wordmark;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.62, curve: Curves.easeOutCubic),
    );
    _scale = Tween<double>(begin: .88, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.68, curve: Curves.easeOutBack),
      ),
    );
    _wordmark = Tween<Offset>(
      begin: const Offset(0, .18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(.28, .9, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    Future<void>.delayed(const Duration(milliseconds: 1900), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, __, ___) => const AuthGateV59(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CreatorOSDesign.bg,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, __) => FadeTransition(
            opacity: _fade,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: _scale.value,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: CreatorOSDesign.surface2,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: CreatorOSDesign.border,
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: CreatorOSDesign.violet.withOpacity(.16),
                          blurRadius: 28,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'C',
                        style: TextStyle(
                          color: CreatorOSDesign.text,
                          fontSize: 52,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -3,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SlideTransition(
                  position: _wordmark,
                  child: const Column(
                    children: [
                      Text(
                        'CreatorOS',
                        style: TextStyle(
                          color: CreatorOSDesign.text,
                          fontSize: 30,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.8,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'CREATE  •  ENHANCE  •  SHARE',
                        style: TextStyle(
                          color: CreatorOSDesign.muted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
