import 'package:flutter/material.dart';
import 'package:inapp_browser/src/browser.dart';
export 'package:inapp_browser/src/browser.dart';

class InappBrowser {
  static Future<void> showPopUpBrowser(BuildContext context, Uri uri) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(side: BorderSide.none),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Browser(url: uri),
      ),
    );
  }
}
