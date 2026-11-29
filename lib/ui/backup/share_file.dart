import 'dart:io';

import 'package:share_plus/share_plus.dart';

/// Hands [file], of MIME [type], to the phone's share menu (WhatsApp, Drive,
/// e-mail…); true once an app was chosen, false when the menu closed
/// without one. The menu takes its own copy (kept in kibuo's cache until
/// the next share), so the caller may delete [file] as soon as it returns.
typedef ShareFile = Future<bool> Function(File file, {required String type});

/// [ShareFile] through `share_plus` (the CSV export and a backup's copy,
/// PRODUCT, 29 November 2026).
Future<bool> shareFile(File file, {required String type}) async {
  final result = await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path, mimeType: type)]),
  );
  return result.status == ShareResultStatus.success;
}
