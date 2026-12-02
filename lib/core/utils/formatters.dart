/// Day-first numeric dates read the same in all three languages. `intl` has no
/// Kinyarwanda date data, so its formatters are not used.
String formatDateTime(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}

/// 7000 becomes `7,000`, as prices are written on the website.
String formatAmount(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (match) => '${match[1]},',
);

/// The number students call for help, as published on the website.
const String supportPhoneNumber = '0786105077';

/// 754 seconds become `12:34`, as a countdown is read.
String formatCountdown(Duration value) {
  final total = value.isNegative ? 0 : value.inSeconds;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(total ~/ 60)}:${two(total % 60)}';
}
