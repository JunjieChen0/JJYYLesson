import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';

/// Opens [uri] in the browser, or copies it when no browser starts.
Future<void> openExternalLink(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  final copied = context.l10n.portal86('$uri');
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    // Handled below like a refusal.
  }
  if (opened) return;
  await Clipboard.setData(ClipboardData(text: '$uri'));
  messenger.showSnackBar(SnackBar(content: Text(copied)));
}
