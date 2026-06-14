import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../core/constants.dart';
import '../../widgets/settings_dialog.dart';
import '../welcome/welcome.dart';
import '../../services/auth_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // --- Dynamic Settings Variables ---
  int focusTime = 21;
  int revisionTime = 4;
  int breakTime = 5;
  int longRevisionTime = 20;
  int longBreakTime = 30;
  bool autoAdjustment = true;

  // Timer Logic Variables
  String currentPhase = 'focus';
  int loopCount = 1;
  late int timeLeft;
  bool isActive = false;
  Timer? _timer;

  bool _isLoadingSettings = true;

  // --- Audio Player Instance ---
  final AudioPlayer _audioPlayer = AudioPlayer();

  // --- Fetch settings from Firestore ---
  Future<void> _fetchSettingsFromFirebase() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

        if (doc.exists && doc.data()!.containsKey('settings')) {
          final settings = doc.data()!['settings'];

          setState(() {
            focusTime = (settings['focus'] ?? 1260) ~/ 60;
            revisionTime = (settings['revision'] ?? 240) ~/ 60;
            breakTime = (settings['break'] ?? 300) ~/ 60;
            longRevisionTime = (settings['longRevision'] ?? 1200) ~/ 60;
            longBreakTime = (settings['longBreak'] ?? 1800) ~/ 60;
            autoAdjustment = settings['autoAdjustment'] ?? true;
          });
        }
      } catch (e) {
        print("Error fetching settings: $e");
      }
    }

    setState(() {
      timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
      _isLoadingSettings = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchSettingsFromFirebase();
    timeLeft = focusTime * 60;
  }

  Map<String, dynamic> getPhaseDetails(String phase) {
    switch (phase) {
      case 'focus':
        return {'title': 'Focus Time', 'color': const Color(0xFF6B66FF), 'duration': focusTime * 60};
      case 'revision':
        return {'title': 'Revision Time', 'color': const Color(0xFFFFA500), 'duration': revisionTime * 60};
      case 'break':
        return {'title': 'Break Time', 'color': const Color(0xFF00C896), 'duration': breakTime * 60};
      case 'longRevision':
        return {'title': 'Long Revision', 'color': const Color(0xFFFFA500), 'duration': longRevisionTime * 60};
      case 'longBreak':
        return {'title': 'Long Break', 'color': const Color(0xFF00C896), 'duration': longBreakTime * 60};
      default:
        return {'title': 'Focus Time', 'color': const Color(0xFF6B66FF), 'duration': focusTime * 60};
    }
  }

  // --- Audio Sequence Logic ---
  Future<void> _playPhaseSounds() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/chime.mp3'));
      await _audioPlayer.onPlayerComplete.first;

      String nextSound = '';
      if (currentPhase == 'focus') {
        nextSound = 'sounds/focus.mp3';
      } else if (currentPhase == 'revision' || currentPhase == 'longRevision') {
        nextSound = 'sounds/revision.mp3';
      } else if (currentPhase == 'break' || currentPhase == 'longBreak') {
        nextSound = 'sounds/break.mp3';
      }

      if (nextSound.isNotEmpty) {
        await _audioPlayer.play(AssetSource(nextSound));
      }
    } catch (e) {
      print("Audio playback error: $e");
    }
  }

  // --- NEW: Smart Auto-Flow Logic ---
  void _handlePhaseCompletion() {
    stopTimer(); // Ensure the current tick stops completely

    bool shouldAutoStartNext = false;

    setState(() {
      if (currentPhase == 'focus') {
        currentPhase = (loopCount == 4) ? 'longRevision' : 'revision';
        shouldAutoStartNext = true; // Auto-start the revision!
      } else if (currentPhase == 'revision') {
        currentPhase = 'break';
        shouldAutoStartNext = true; // Auto-start the break!
      } else if (currentPhase == 'longRevision') {
        currentPhase = 'longBreak';
        shouldAutoStartNext = true; // Auto-start the long break!
      } else if (currentPhase == 'break' || currentPhase == 'longBreak') {
        currentPhase = 'focus';
        loopCount = (loopCount == 4) ? 1 : loopCount + 1;
        // Auto-start is FALSE here. It waits for the user to manually click Start for the new loop.
        shouldAutoStartNext = false;
      }
      timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
    });

    // If it's still inside the loop, automatically trigger the next timer!
    if (shouldAutoStartNext) {
      startTimer();
    }
  }

  // --- Timer Operations ---
  void startTimer() {
    if (_timer != null) _timer!.cancel();

    final maxDuration = getPhaseDetails(currentPhase)['duration'] as int;
    if (timeLeft == maxDuration) {
      _playPhaseSounds();
    }

    setState(() => isActive = true);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          timer.cancel();
          // Replace skipToNext() with our smart completion logic
          _handlePhaseCompletion();
        }
      });
    });
  }

  void stopTimer() {
    _timer?.cancel();
    _audioPlayer.stop();
    setState(() => isActive = false);
  }

  void resetTimer() {
    stopTimer();
    setState(() {
      timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
    });
  }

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
        loopCount = (loopCount == 4) ? 1 : loopCount + 1;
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

  String formatTime(int totalSeconds) {
    int h = totalSeconds ~/ 3600;
    int m = (totalSeconds % 3600) ~/ 60;
    int s = totalSeconds % 60;

    if (h > 0) {
      return "$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
    } else {
      return "${m.toString()}:${s.toString().padLeft(2, '0')}";
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2A2F40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Log Out', style: TextStyle(color: Colors.white)),
          content: const Text(
              'Are you sure you want to log out of your account?',
              style: TextStyle(color: Colors.white70)
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final authService = AuthService();
                await authService.signOut();
                if (context.mounted) {
                  Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const WelcomeScreen())
                  );
                }
              },
              child: const Text('Log Out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _openSettings() async {
    bool wasActive = isActive;
    if (isActive) stopTimer();

    final newSettings = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => SettingsDialogPopup(
        focus: focusTime,
        revision: revisionTime,
        breakT: breakTime,
        longRev: longRevisionTime,
        longBreak: longBreakTime,
        autoAdj: autoAdjustment,
      ),
    );

    if (newSettings != null) {
      setState(() {
        focusTime = newSettings['focus'];
        revisionTime = newSettings['revision'];
        breakTime = newSettings['break'];
        longRevisionTime = newSettings['longRevision'];
        longBreakTime = newSettings['longBreak'];
        autoAdjustment = newSettings['autoAdjustment'];

        timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
            'settings': {
              'focus': focusTime * 60,
              'revision': revisionTime * 60,
              'break': breakTime * 60,
              'longRevision': longRevisionTime * 60,
              'longBreak': longBreakTime * 60,
              'autoAdjustment': autoAdjustment,
            }
          });
        } catch (e) {
          print("Error saving settings to Firestore: $e");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to save settings to the cloud.')),
            );
          }
        }
      }
    } else {
      if (wasActive) startTimer();
    }
  }

  @override
  Widget build(BuildContext context) {

    if (_isLoadingSettings) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final phaseData = getPhaseDetails(currentPhase);
    final totalDuration = phaseData['duration'] as int;
    final progress = timeLeft / totalDuration;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.appBar,
        elevation: 0,
        title: const Text(
            'Promodoor',
            style: TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 1.5)
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: _openSettings,
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white),
            onPressed: () => _showLogoutDialog(context),
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            Text(
              '$loopCount of 4',
              style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 1.2),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(icon: const Icon(Icons.arrow_back_ios, color: Colors.white70), iconSize: 28, onPressed: skipToPrevious),
                const SizedBox(width: 8),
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
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: timeLeft >= 3600 ? 48 : 56,
                        fontWeight: FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()]
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(icon: const Icon(Icons.arrow_forward_ios, color: Colors.white70), iconSize: 28, onPressed: skipToNext),
              ],
            ),
            const SizedBox(height: 60),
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
            Text(
              phaseData['title'],
              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w400, letterSpacing: 0.5),
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton(String text, VoidCallback? onPressed) {
    final bool isDisabled = onPressed == null;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white30,
        side: BorderSide(
            color: isDisabled ? Colors.white30 : Colors.white,
            width: 1.5
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w400)),
    );
  }
}