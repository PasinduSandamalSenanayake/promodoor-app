import 'package:flutter/material.dart';
import '../core/constants.dart';

class SettingsDialogPopup extends StatefulWidget {
  final int focus;
  final int revision;
  final int breakT;
  final int longRev;
  final int longBreak;
  final bool autoAdj;

  const SettingsDialogPopup({
    super.key, required this.focus, required this.revision, required this.breakT,
    required this.longRev, required this.longBreak, required this.autoAdj
  });

  @override
  State<SettingsDialogPopup> createState() => _SettingsDialogPopupState();
}

class _SettingsDialogPopupState extends State<SettingsDialogPopup> {
  late int _focus;
  late int _revision;
  late int _break;
  late int _longRev;
  late int _longBreak;
  late bool _autoAdj;

  // Base ratio constants (21 : 4 : 5 : 20 : 30)
  final double _ratioFocus = 21.0;
  final double _ratioRev = 4.0;
  final double _ratioBreak = 5.0;
  final double _ratioLongRev = 20.0;
  final double _ratioLongBreak = 30.0;

  @override
  void initState() {
    super.initState();
    _focus = widget.focus;
    _revision = widget.revision;
    _break = widget.breakT;
    _longRev = widget.longRev;
    _longBreak = widget.longBreak;
    _autoAdj = widget.autoAdj;
  }

  void _resetToDefault() {
    setState(() {
      _focus = 21;
      _revision = 4;
      _break = 5;
      _longRev = 20;
      _longBreak = 30;
      _autoAdj = true;
    });
  }

  String _formatSettingsTime(int totalMinutes) {
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }
    int hours = totalMinutes ~/ 60;
    int minutes = totalMinutes % 60;
    if (minutes == 0) {
      return '$hours H';
    }
    return '$hours H $minutes min';
  }

  // Smart Auto-Adjustment Logic
  void _updateSlider(String type, int newValue) {
    if (!_autoAdj) {
      setState(() {
        if (type == 'focus') _focus = newValue;
        else if (type == 'revision') _revision = newValue;
        else if (type == 'break') _break = newValue;
        else if (type == 'longRev') _longRev = newValue;
        else if (type == 'longBreak') _longBreak = newValue;
      });
      return;
    }

    double k = 1.0;
    if (type == 'focus') k = newValue / _ratioFocus;
    else if (type == 'revision') k = newValue / _ratioRev;
    else if (type == 'break') k = newValue / _ratioBreak;
    else if (type == 'longRev') k = newValue / _ratioLongRev;
    else if (type == 'longBreak') k = newValue / _ratioLongBreak;

    setState(() {
      if (type == 'focus') _focus = newValue;
      else _focus = (_ratioFocus * k).round().clamp(5, 180);

      if (type == 'revision') _revision = newValue;
      else _revision = (_ratioRev * k).round().clamp(1, 30);

      if (type == 'break') _break = newValue;
      else _break = (_ratioBreak * k).round().clamp(1, 30);

      if (type == 'longRev') _longRev = newValue;
      // UPGRADE: Upper clamp limit raised to 120 minutes (2 Hours)
      else _longRev = (_ratioLongRev * k).round().clamp(5, 120);

      if (type == 'longBreak') _longBreak = newValue;
      // UPGRADE: Upper clamp limit raised to 180 minutes (3 Hours)
      else _longBreak = (_ratioLongBreak * k).round().clamp(5, 180);
    });
  }

  Widget _buildSliderItem(String title, int value, double min, double max, String minLabel, String maxLabel, Function(double) onChanged) {
    String formattedValue = _formatSettingsTime(value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w400)),
            Text(formattedValue, style: const TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white24,
            thumbColor: Colors.white,
            overlayColor: Colors.white.withOpacity(0.1),
            trackHeight: 2.0,
            valueIndicatorTextStyle: const TextStyle(color: Colors.white),
            valueIndicatorColor: Colors.transparent,
            showValueIndicator: ShowValueIndicator.always,
          ),
          child: Slider(
            value: value.toDouble(),
            min: min,
            max: max,
            divisions: (max - min).toInt(),
            label: formattedValue,
            onChanged: onChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(minLabel, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              Text(maxLabel, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF161B26),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white24, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Settings', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w500)),
              const SizedBox(height: 24),

              _buildSliderItem('Focus Time', _focus, 5, 180, '5 min', '3 H', (val) => _updateSlider('focus', val.toInt())),
              _buildSliderItem('Revision Time', _revision, 1, 30, '1 min', '30 min', (val) => _updateSlider('revision', val.toInt())),
              _buildSliderItem('Break Time', _break, 1, 30, '1 min', '30 min', (val) => _updateSlider('break', val.toInt())),

              // UPGRADE: Max slider value set to 120, label changed to '2 H'
              _buildSliderItem('Long Revision Time', _longRev, 5, 120, '5 min', '2 H', (val) => _updateSlider('longRev', val.toInt())),

              // UPGRADE: Max slider value set to 180, label changed to '3 H'
              _buildSliderItem('Long Break Time', _longBreak, 5, 180, '5 min', '3 H', (val) => _updateSlider('longBreak', val.toInt())),

              Row(
                children: [
                  Theme(
                    data: Theme.of(context).copyWith(unselectedWidgetColor: Colors.white54),
                    child: Checkbox(
                      value: _autoAdj,
                      activeColor: AppColors.primary,
                      onChanged: (val) => setState(() => _autoAdj = val ?? false),
                    ),
                  ),
                  const Text('Auto adjustment', style: TextStyle(color: Colors.white)),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: _resetToDefault,
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white)),
                    child: const Text('Default'),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context, {
                        'focus': _focus,
                        'revision': _revision,
                        'break': _break,
                        'longRevision': _longRev,
                        'longBreak': _longBreak,
                        'autoAdjustment': _autoAdj,
                      });
                    },
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white)),
                    child: const Text('Save'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white)),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}