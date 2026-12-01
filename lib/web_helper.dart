// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

class WebHelper {
  static bool get isOnline => html.window.navigator.onLine ?? true;
  static String get userAgent => html.window.navigator.userAgent;

  static void listenOnline(void Function(bool online) onChange) {
    html.window.onOnline.listen((_) => onChange(true));
    html.window.onOffline.listen((_) => onChange(false));
  }
}
