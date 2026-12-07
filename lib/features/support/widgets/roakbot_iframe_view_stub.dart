import 'package:flutter/material.dart';
import 'package:inapp_browser/inapp_browser.dart';
import '../../../core/services/roakbot/roakbot_service.dart';

class RoakbotIframePlatformImpl extends StatelessWidget {
  final double width;
  final double height;

  const RoakbotIframePlatformImpl({
    super.key,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Browser(url: Uri.parse(RoakbotService.widgetUrl));
  }
}
