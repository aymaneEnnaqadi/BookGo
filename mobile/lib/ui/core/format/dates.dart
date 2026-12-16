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
String formatDate(DateTime date) =>
    '${date.day == 1 ? '1er' : date.day} ${_months[date.month - 1]} '
    '${date.year}';
