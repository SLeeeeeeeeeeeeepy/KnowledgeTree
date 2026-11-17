import 'package:intl/intl.dart';

final _dateFormat = DateFormat('MMM d, y');
final _timeFormat = DateFormat('HH:mm');
final _dateTimeFormat = DateFormat('MMM d, y  HH:mm');

extension DateFormatExt on DateTime {
  String toDateString() => _dateFormat.format(this);
  String toTimeString() => _timeFormat.format(this);
  String toDateTimeString() => _dateTimeFormat.format(this);
}
