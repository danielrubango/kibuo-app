import 'package:flutter/material.dart';

/// The clock, as [showTimePicker] opens it, with a typed hour read the way
/// the clock shows it.
///
/// Flutter shows a 24-hour clock when the app's language writes times that
/// way (French), but reads a typed hour by the phone's 12/24-hour setting
/// alone: on a phone set to 12 hours, « 8 » typed after noon became 20:00,
/// and « 14 » was refused (docs/CAS-PARTICULIERS.md, 29 November 2026).
/// tool/check.sh refuses the bare Flutter clock anywhere else.
Future<TimeOfDay?> showKibuoClock(BuildContext context, TimeOfDay initial) {
  final shown = MaterialLocalizations.of(context).timeOfDayFormat(
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return showTimePicker(
    context: context,
    initialTime: initial,
    builder: hourFormat(of: shown) == HourFormat.h
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
  );
}
