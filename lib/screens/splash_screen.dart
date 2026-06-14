import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:promodoor/screens/welcome/welcome.dart';

import 'dashboard/dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _ringAnimation;

  String _displayText = "Focus";

  @override
  void initState() {
    super.initState();

    // --- SLOWER Animation Logic ---
    _animationController = AnimationController(
      vsync: this,
      // CHANGED: Increased from 500ms to 1000ms (1 full second) for a calm breathing effect
      duration: const Duration(milliseconds: 1000),
    );

    _ringAnimation = Tween<double>(begin: 200.0, end: 230.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    int pulseCount = 0;

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        pulseCount++;
        if (pulseCount < 3) {
          _animationController.forward();
        }
      }
    });

    _animationController.forward();

    // --- ADJUSTED Text Sequence ---
    // Changed timing slightly so the text changes match the longer 6-second animation
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _displayText = "Revise");
    });

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) setState(() => _displayText = "Be a Professional");
    });

    // --- ADJUSTED Navigation ---
    // CHANGED: Increased from 5 seconds to 6.5 seconds so the 3 slow pulses have time to finish!
    Future.delayed(const Duration(milliseconds: 6500), () {
      if (mounted) {
        final user = FirebaseAuth.instance.currentUser;

        if (user != null) {
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DashboardScreen())
          );
        } else {
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen())
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF161B26),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Expanding ring with the logo (Locked inside a 230x230 box)
            SizedBox(
              width: 230,
              height: 230,
              child: Center(
                child: AnimatedBuilder(
                  animation: _ringAnimation,
                  builder: (context, child) {
                    return Container(
                      width: _ringAnimation.value,
                      height: _ringAnimation.value,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B66FF).withOpacity(0.4),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: child,
                    );
                  },
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 200,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 60),

            // Fixed SizedBox added to prevent layout shifting
            SizedBox(
              height: 80,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
                  return Stack(
                    alignment: Alignment.topCenter,
                    children: <Widget>[
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  );
                },
                child: Text(
                  _displayText,
                  key: ValueKey<String>(_displayText),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}