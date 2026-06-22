import 'package:flutter/material.dart';

class AppTimeField extends StatelessWidget {
  const AppTimeField({
    required this.controller,
    required this.label,
    required this.icon,
    this.enabled = true,
    this.validator,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool enabled;
  final FormFieldValidator<String>? validator;

  Future<void> _pickTime(BuildContext context) async {
    if (!enabled) {
      return;
    }

    final TimeOfDay? selectedTime = await showTimePicker(
      context: context,
      initialTime: _initialTime,
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (selectedTime == null) {
      return;
    }

    if (!context.mounted) {
      return;
    }

    controller.text = selectedTime.format(context);
  }

  TimeOfDay get _initialTime {
    final RegExpMatch? match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM|a\.m\.|p\.m\.)?$',
      caseSensitive: false,
    ).firstMatch(controller.text.trim());

    if (match == null) {
      return TimeOfDay.now();
    }

    int hour = int.tryParse(match.group(1) ?? '') ?? TimeOfDay.now().hour;
    final int minute = int.tryParse(match.group(2) ?? '') ?? 0;
    final String marker = (match.group(3) ?? '').toLowerCase();

    if ((marker == 'pm' || marker == 'p.m.') && hour < 12) {
      hour += 12;
    }

    if ((marker == 'am' || marker == 'a.m.') && hour == 12) {
      hour = 0;
    }

    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return TimeOfDay.now();
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      readOnly: true,
      enabled: enabled,
      onTap: () {
        _pickTime(context);
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: const Icon(Icons.expand_more),
      ),
    );
  }
}
