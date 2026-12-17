const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// For example « 14 décembre 2026 ».
String formatDate(DateTime date) => '${_day(date)} ${date.year}';

/// For example « 17 décembre, 10:05 ».
String formatDayAndTime(DateTime date) =>
    '${_day(date)}, ${date.hour}:${'${date.minute}'.padLeft(2, '0')}';

String _day(DateTime date) =>
    '${date.day == 1 ? '1er' : date.day} ${_months[date.month - 1]}';
