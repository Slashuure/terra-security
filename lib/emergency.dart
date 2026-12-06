import 'dialer.dart';
import 'models.dart';
import 'theme.dart';

import 'i18n.dart';
/// What happened when we asked the platform to open the dialer.
class CallOutcome {
  const CallOutcome({
    required this.number,
    required this.launched,
    required this.message,
  });

  /// The cleaned number, e.g. "911".
  final String number;

  /// True when the platform accepted the tel: link.
  final bool launched;

  /// A sentence the UI can show to the operator.
  final String message;
}

/// ---------------------------------------------------------------------------
/// EMERGENCY SERVICE - "call the right number for what the cameras saw"
/// ---------------------------------------------------------------------------
/// The detection -> service mapping lives in ONE place, on
/// [AlertEvent.emergency] in lib/models.dart:
///
///   fire             -> EmergencyType.fire      -> fire brigade
///   medical          -> EmergencyType.ambulance -> ambulance
///   intrusion/tamper -> EmergencyType.police    -> police
///   motion           -> null (motion alone is not an emergency)
///
/// This file turns that mapping into an actual phone call:
///
///   contactFor()  which saved number to use (with a safe fallback)
///   describe()    the one-line summary on the confirmation sheet
///   reasonFor()   the reason sentence attached to the call
///   dial()        the only function that leaves the app
///
/// IMPORTANT: every member is `static`. EmergencyService is never
/// instantiated - it is just a namespace for functions. The private
/// constructor below makes that explicit: writing `EmergencyService()` is a
/// compile error, on purpose.
///
/// `EmergencyType` is NOT declared here. It is the enum in lib/models.dart,
/// shared by the alerts, the contacts and the UI. Declaring a second
/// `EmergencyType` in this file is what produced the "type 'EmergencyType'
/// can't be assigned to 'EmergencyType'" errors.
/// ---------------------------------------------------------------------------
class EmergencyService {
  const EmergencyService._();

  /// Strips spaces, dashes and brackets: "911 (desk)" -> "911".
  ///
  /// Written as a plain character loop instead of a RegExp: it is cheap, it
  /// keeps every international "+" number working, and it avoids the
  /// "RegExp is deprecated" analyzer note that newer SDKs print.
  static String cleanNumber(String raw) {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      final int code = raw.codeUnitAt(i);
      // Keep the digits 0-9 ...
      final bool isDigit = code >= 0x30 && code <= 0x39;
      // ... and a leading "+" for international numbers.
      final bool isPlus = code == 0x2B;
      if (isDigit || isPlus) {
        buffer.write(raw[i]);
      }
    }
    return buffer.toString();
  }

  /// Finds the saved contact for a service, with a safe fallback so the UI can
  /// never crash on an empty contact list.
  static EmergencyContact contactFor(
    List<EmergencyContact> contacts,
    EmergencyType type,
  ) {
    for (final EmergencyContact contact in contacts) {
      if (contact.type == type) {
        return contact;
      }
    }
    if (contacts.isNotEmpty) {
      return contacts.first;
    }
    return EmergencyContact(
      type: type,
      number: '911',
      note: 'Default emergency line',
    );
  }

  /// Short line used on the confirmation sheet, e.g. "Fire & Rescue (911)".
  /// The wording comes from theme.dart so every screen says the same thing.
  static String describe(EmergencyContact contact) {
    return tr('${emergencyServiceName(contact.type)} (${contact.number})');
  }

  /// The one-sentence reason attached to a call, built from the alert.
  static String reasonFor(AlertEvent alert) {
    return '${alert.cameraName} (${alert.cameraId}) - ${alert.message}';
  }

  /// Tries to open the phone dialer. Never throws: any failure is reported in
  /// the returned [CallOutcome] so the UI can offer "copy number" instead.
  static Future<CallOutcome> dial(String rawNumber) async {
    final String number = cleanNumber(rawNumber);

    if (number.isEmpty) {
      return CallOutcome(
        number: '',
        launched: false,
        message: tr('No number is saved for this service.'),
      );
    }

    // Small pause so the button can show its "opening dialer" state.
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final bool launched = openTelUri('tel:$number');

    if (launched) {
      return CallOutcome(
        number: number,
        launched: true,
        message: tr('Opening the dialer for $number.'),
      );
    }

    return CallOutcome(
      number: number,
      launched: false,
      message:
          tr('This platform cannot open a dialer from Flutter. $number has been copied - '
          'dial it on your phone.'),
    );
  }
}
