import 'package:flutter/material.dart';
import 'dart:async';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../core/constants.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Timer State
  int focusTime = 21 * 60;
  int timeLeft = 21 * 60;
  bool isActive = false;
  int loopCount = 1;
  String phase = 'Focus Time';

  Timer? _timer;
  final AudioPlayer _audioPlayer = AudioPlayer();

  String formatTime(int totalSeconds) {
    int h = totalSeconds ~/ 3600;
    int m = (totalSeconds % 3600) ~/ 60;
    int s = totalSeconds % 60;

    String mStr = m.toString().padLeft(2, '0');
    String sStr = s.toString().padLeft(2, '0');

    if (h > 0) return "${h.toString().padLeft(2, '0')}:$mStr:$sStr";
    return "$mStr:$sStr";
  }

  void startTimer() {
    if (_timer != null) _timer!.cancel();
    setState(() => isActive = true);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          timer.cancel();
          handlePhaseTransition();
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
    setState(() => timeLeft = focusTime);
  }

  void handlePhaseTransition() async {
    // Play the chime (Ensure assets/sounds/chime.mp3 exists!)
    await _audioPlayer.play(AssetSource('sounds/chime.mp3'));

    setState(() {
      isActive = false;
      timeLeft = focusTime; // Temporarily just resetting to focus for UI testing
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0F1B),
        title: const Text('Promodoor', style: TextStyle(color: AppColors.textMain, letterSpacing: 1.5)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: AppColors.textMain),
            onPressed: () { /* TODO: Open Native Settings Modal */ },
          ),
          IconButton(
            icon: const Icon(Icons.person, color: AppColors.textMain),
            onPressed: () { /* TODO: Open Native Profile Modal */ },
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$loopCount of 4',
              style: const TextStyle(color: AppColors.textMain, fontSize: 24, letterSpacing: 2),
            ),
            const SizedBox(height: 40),

            // The glowing circular timer
            CircularPercentIndicator(
              radius: 160.0,
              lineWidth: 12.0,
              percent: timeLeft / focusTime, // Calculates progress 0.0 to 1.0
              circularStrokeCap: CircularStrokeCap.round,
              progressColor: AppColors.primaryGlow, // Uses your brand purple!
              backgroundColor: AppColors.textMain.withOpacity(0.1),
              center: Text(
                formatTime(timeLeft),
                style: const TextStyle(
                    color: AppColors.textMain,
                    fontSize: 60,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()]
                ),
              ),
            ),

            const SizedBox(height: 40),

            // Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: isActive ? null : startTimer,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.textMain, side: const BorderSide(color: AppColors.textMain)),
                  child: const Text('Start', style: TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 16),
                OutlinedButton(
                  onPressed: isActive ? stopTimer : null,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.textMain, side: const BorderSide(color: AppColors.textMain)),
                  child: const Text('Stop', style: TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 16),
                OutlinedButton(
                  onPressed: resetTimer,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.textMain, side: const BorderSide(color: AppColors.textMain)),
                  child: const Text('Reset', style: TextStyle(fontSize: 18)),
                ),
              ],
            ),

            const SizedBox(height: 20),
            Text(
              phase,
              style: const TextStyle(color: AppColors.textMain, fontSize: 32, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}