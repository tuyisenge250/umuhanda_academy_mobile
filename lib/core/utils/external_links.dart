import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import 'formatters.dart';

/// Hands a link to another app: the dialer, WhatsApp, YouTube or the browser.
/// Returns false when nothing could open it.
typedef LinkOpener = Future<bool> Function(Uri uri);

final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => (uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  },
);

/// Opens [uri], and tells the student when the phone cannot.
Future<void> openLink(BuildContext context, WidgetRef ref, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = AppLocalizations.of(context).linkFailed;
  if (!await ref.read(linkOpenerProvider)(uri)) {
    messenger.showSnackBar(SnackBar(content: Text(failed)));
  }
}

final Uri supportCallLink = Uri(scheme: 'tel', path: supportPhoneNumber);

/// WhatsApp wants the number with the country code and no leading zero.
final Uri supportWhatsAppLink = Uri.https('wa.me', '25$supportPhoneNumber');

final Uri websiteExamLink = Uri.https('www.umuhandawacu.com', 'examination');
