import 'package:flutter/material.dart';
import 'dart:async';
import 'package:percent_indicator/percent_indicator.dart';
import '../../core/constants.dart';
import '../auth/sign_in_screen.dart';

class GuestModeScreen extends StatefulWidget {
  const GuestModeScreen({super.key});

  @override
  State<GuestModeScreen> createState() => _GuestModeScreenState();
}

class _GuestModeScreenState extends State<GuestModeScreen> {
  // Timer Logic Variables
  String currentPhase = 'focus';
  int loopCount = 1;
  int timeLeft = 21 * 60; // Starts with Focus time (21 minutes)
  bool isActive = false;
  Timer? _timer;

  // Defines the colors, titles, and times for the guest mode phases
  Map<String, dynamic> getPhaseDetails(String phase) {
    switch (phase) {
      case 'focus':
        return {'title': 'Focus Time', 'color': const Color(0xFF6B66FF), 'duration': 21 * 60};
      case 'revision':
        return {'title': 'Revision Time', 'color': const Color(0xFFFFA500), 'duration': 4 * 60};
      case 'break':
        return {'title': 'Break Time', 'color': const Color(0xFF00C896), 'duration': 5 * 60};
      case 'longRevision':
        return {'title': 'Long Revision', 'color': const Color(0xFFFFA500), 'duration': 20 * 60};
      case 'longBreak':
        return {'title': 'Long Break', 'color': const Color(0xFF00C896), 'duration': 30 * 60};
      default:
        return {'title': 'Focus Time', 'color': const Color(0xFF6B66FF), 'duration': 21 * 60};
    }
  }

  // --- Timer Operations ---
  void startTimer() {
    if (_timer != null) _timer!.cancel();
    setState(() => isActive = true);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          timer.cancel();
          skipToNext(); // Auto-advance to the next phase
        }
      });
    });
  }

  void stopTimer() {
    _timer?.cancel();
    setState(() => isActive = false);
  }

  void resetTimer() {
    stopTimer();
    setState(() {
      timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
    });
  }

  // --- Navigation Operations (The Arrows) ---
  void skipToNext() {
    stopTimer();
    setState(() {
      if (currentPhase == 'focus') {
        currentPhase = (loopCount == 4) ? 'longRevision' : 'revision';
      } else if (currentPhase == 'revision') {
        currentPhase = 'break';
      } else if (currentPhase == 'longRevision') {
        currentPhase = 'longBreak';
      } else if (currentPhase == 'break' || currentPhase == 'longBreak') {
        currentPhase = 'focus';
        loopCount = (loopCount == 4) ? 1 : loopCount + 1; // Increment loop or reset
      }
      timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
    });
  }

  void skipToPrevious() {
    stopTimer();
    setState(() {
      if (currentPhase == 'focus') {
        if (loopCount == 1) {
          currentPhase = 'longBreak';
          loopCount = 4;
        } else {
          currentPhase = 'break';
          loopCount--;
        }
      } else if (currentPhase == 'revision') {
        currentPhase = 'focus';
      } else if (currentPhase == 'break') {
        currentPhase = 'revision';
      } else if (currentPhase == 'longRevision') {
        currentPhase = 'focus';
      } else if (currentPhase == 'longBreak') {
        currentPhase = 'longRevision';
      }
      timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
    });
  }

  // --- UI Formatters ---
  String formatTime(int totalSeconds) {
    int m = totalSeconds ~/ 60;
    int s = totalSeconds % 60;
    return "${m.toString()}:${s.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phaseData = getPhaseDetails(currentPhase);
    final totalDuration = phaseData['duration'] as int;
    final progress = timeLeft / totalDuration;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.appBar,
        elevation: 0,
        title: const Text(
            'Promodoor',
            style: TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 1.5)
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onPressed: () {
              // Guests clicking the profile icon are prompted to sign in
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SignInScreen()));
            },
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),

            // Loop Counter
            Text(
              '$loopCount of 4',
              style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 1.2),
            ),
            const SizedBox(height: 40),

            // Main Timer Area (Arrows + Circle)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Left Arrow
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white70),
                  iconSize: 28,
                  onPressed: skipToPrevious,
                ),

                const SizedBox(width: 8),

                // Circular Timer
                CircularPercentIndicator(
                  radius: 130.0,
                  reverse: true,
                  lineWidth: 15.0,
                  percent: progress.clamp(0.0, 1.0),
                  circularStrokeCap: CircularStrokeCap.round,
                  progressColor: phaseData['color'],
                  backgroundColor: (phaseData['color'] as Color).withOpacity(0.2),
                  center: Text(
                    formatTime(timeLeft),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 56,
                        fontWeight: FontWeight.w400,
                        fontFeatures: [FontFeature.tabularFigures()]
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Right Arrow
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios, color: Colors.white70),
                  iconSize: 28,
                  onPressed: skipToNext,
                ),
              ],
            ),

            const SizedBox(height: 60),

            // Start / Stop / Reset Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildControlButton('start', isActive ? null : startTimer),
                const SizedBox(width: 16),
                _buildControlButton('stop', isActive ? stopTimer : null),
                const SizedBox(width: 16),
                _buildControlButton('reset', resetTimer),
              ],
            ),

            const Spacer(flex: 1),

            // Phase Title Label
            Text(
              phaseData['title'],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.5,
              ),
            ),

            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }

  // Precise outlined button style for the controls
  // Precise outlined button style for the controls
  Widget _buildControlButton(String text, VoidCallback? onPressed) {
    // Check if the button is currently disabled
    final bool isDisabled = onPressed == null;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white30, // The gray text color when disabled
        side: BorderSide(
            color: isDisabled ? Colors.white30 : Colors.white, // The gray border when disabled
            width: 1.5
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w400)),
    );
  }
}