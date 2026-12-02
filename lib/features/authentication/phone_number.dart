/// The server's rule: ten digits starting 073, 078 or 079.
final RegExp _serverRule = RegExp(r'^07[389]\d{7}$');

/// Returns the number as the server expects it, or null when it cannot be one.
/// Accepts spaces, dashes and the +250 country code.
String? normalizeRwandanPhone(String input) {
  var digits = input.replaceAll(RegExp(r'[\s\-()]'), '');
  if (digits.startsWith('+250')) {
    digits = '0${digits.substring(4)}';
  } else if (digits.startsWith('250') && digits.length == 12) {
    digits = '0${digits.substring(3)}';
  }
  return _serverRule.hasMatch(digits) ? digits : null;
}
