class BrowserNotifications {
  bool get supported => false;

  /// granted / denied / default / unsupported
  String get permission => 'unsupported';

  bool get granted => false;

  bool get denied => false;

  String get detail =>
      'Desktop notifications need the web build. Native push requires a '
      'messaging plugin this project does not include.';

  Future<String> request() async => 'unsupported';

  bool show(String title, String body) => false;
}

BrowserNotifications createBrowserNotifications() => BrowserNotifications();
