import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:percent_indicator/percent_indicator.dart';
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
  // These replace the hardcoded numbers so the user can change them!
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

  // --- NEW: Fetch settings from Firestore ---
  Future<void> _fetchSettingsFromFirebase() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

        if (doc.exists && doc.data()!.containsKey('settings')) {
          final settings = doc.data()!['settings'];

          setState(() {
            // Divide by 60 to convert the saved seconds back into minutes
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

    // Once data is loaded (or if it failed, using defaults), setup the timer and stop loading
    setState(() {
      timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
      _isLoadingSettings = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchSettingsFromFirebase();
    timeLeft = focusTime * 60; // Initialize with the dynamic focus time
  }

  // Defines the colors, titles, and now DYNAMIC times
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
          skipToNext();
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

  // --- UI Formatters ---
  String formatTime(int totalSeconds) {
    int h = totalSeconds ~/ 3600;         // Calculates the whole hours
    int m = (totalSeconds % 3600) ~/ 60;  // Calculates the remaining minutes
    int s = totalSeconds % 60;            // Calculates the remaining seconds

    if (h > 0) {
      // If it's an hour or more, return H:MM:SS format
      // padLeft ensures that 1 hour and 5 minutes looks like 1:05:00 instead of 1:5:00
      return "$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
    } else {
      // If it's under an hour, return standard M:SS format
      return "${m.toString()}:${s.toString().padLeft(2, '0')}";
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // --- Logout Dialog ---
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

  // --- Settings Dialog Trigger ---
  // --- Settings Dialog Trigger ---
  void _openSettings() async {
    // Pause the timer if they open settings
    bool wasActive = isActive;
    if (isActive) stopTimer();

    // Wait for the popup to return new values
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

    // If they hit save, update the state AND Firestore!
    if (newSettings != null) {
      setState(() {
        focusTime = newSettings['focus'];
        revisionTime = newSettings['revision'];
        breakTime = newSettings['break'];
        longRevisionTime = newSettings['longRevision'];
        longBreakTime = newSettings['longBreak'];
        autoAdjustment = newSettings['autoAdjustment'];

        // Reset current time to reflect new settings
        timeLeft = getPhaseDetails(currentPhase)['duration'] as int;
      });

      // --- NEW: Save the updated settings to Firestore ---
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
            // We multiply by 60 because Firestore stores your times in seconds!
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
          // If it fails, show a quick error popup
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to save settings to the cloud.')),
            );
          }
        }
      }

    } else {
      // If they cancelled, just resume timer if it was running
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
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
            'Promodoor',
            style: TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 1.5)
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: _openSettings, // <-- Trigger Settings here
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
                    style: TextStyle( // <-- Removed 'const' from here
                        color: Colors.white,

                        // NEW: Dynamically shrink the text to size 42 if over an hour!
                        fontSize: timeLeft >= 3600 ? 48 : 56,

                        fontWeight: FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()] // <-- Added 'const' here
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
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w400)),
    );
  }
}

