import 'dart:html' as html;

import '../i18n.dart';
/// Browser notification permission and display.
///
/// `request()` must be called from a user gesture (the Enable button); the
/// browser ignores or auto-denies a prompt raised without one.
class BrowserNotifications {
  bool get supported => html.Notification.supported;

  String get permission {
    if (!supported) {
      return tr('unsupported');
    }
    return html.Notification.permission ?? tr('default');
  }

  bool get granted => permission == 'granted';

  bool get denied => permission == 'denied';

  String get detail {
    switch (permission) {
      case 'granted':
        return tr('This browser can show a desktop alert for new emergencies.');
      case 'denied':
        return tr('Notifications are blocked for this site. Allow them in the '
            'browser site settings, then reload.');
      case 'default':
        return tr('Permission has not been granted yet. Enable it to receive '
            'desktop alerts.');
      default:
        return tr('This browser does not support desktop notifications.');
    }
  }

  Future<String> request() async {
    if (!supported) {
      return tr('unsupported');
    }
    try {
      final String result = await html.Notification.requestPermission();
      return result;
    } catch (_) {
      return permission;
    }
  }

  bool show(String title, String body) {
    if (!granted) {
      return false;
    }
    try {
      // The optional tag replaces an older alert instead of stacking one per
      // incident on a busy night.
      html.Notification(title, body: body, tag: 'terra-emergency');
      return true;
    } catch (_) {
      return false;
    }
  }
}

BrowserNotifications createBrowserNotifications() => BrowserNotifications();
