import 'i18n_console.dart';
import 'i18n_strings.dart';
import 'i18n_ui.dart';

/// ---------------------------------------------------------------------------
/// LANGUAGE (ENGLISH / ARABIC)
/// ---------------------------------------------------------------------------
/// The web build translates the console in place: English text is the key, an
/// Arabic dictionary supplies the replacement, and anything missing stays in
/// English. It also flips the document to `dir="rtl"`.
///
/// This is the same model without a package: a phrase map plus a global language
/// flag, exactly like [AppColors]'s light/dark switch. Strings flow through
/// `tr()`; a phrase that is not in the map is returned unchanged.
/// ---------------------------------------------------------------------------
enum TerraLanguage { english, arabic }

class TerraI18n {
  TerraI18n._();

  static TerraLanguage _language = TerraLanguage.english;

  static TerraLanguage get language => _language;

  static bool get isArabic => _language == TerraLanguage.arabic;

  static void use(TerraLanguage language) {
    _language = language;
  }

  /// Arabic for an English phrase, or the phrase itself when untranslated.
  ///
  /// Leading/trailing whitespace is ignored for the lookup so punctuation and
  /// layout spaces do not defeat a match, but the original spacing is kept for
  /// the fallback.
  static String t(String english) {
    if (!isArabic || english.isEmpty) {
      return english;
    }
    final String? direct = uiArabic[english] ??
        _portalArabic[english] ??
        consoleArabic[english] ??
        websiteArabic[english];
    if (direct != null) {
      return direct;
    }
    final String key = english.trim();
    if (key != english) {
      final String? trimmed = uiArabic[key] ??
          _portalArabic[key] ??
          consoleArabic[key] ??
          websiteArabic[key];
      if (trimmed != null) {
        return trimmed;
      }
    }
    if (_hasArabic(english)) {
      return english;
    }
    return _compose(english);
  }

  /// Text that was already Arabic (a translated phrase passed through `tr`
  /// twice) must not be rewritten.
  static bool _hasArabic(String value) {
    for (int i = 0; i < value.length; i++) {
      final int unit = value.codeUnitAt(i);
      if (unit >= 0x0600 && unit <= 0x06FF) {
        return true;
      }
    }
    return false;
  }

  /// Runtime sentences such as `19 of 24 cameras reporting` have no exact
  /// dictionary entry. Translate the static fragments around the values and
  /// leave numbers, codes and names untouched, in the order they appear.
  static String _compose(String english) {
    String out = english;
    for (final List<String> pair in phraseParts) {
      if (out.contains(pair[0])) {
        out = out.replaceAll(pair[0], pair[1]);
      }
    }
    return out;
  }
}

/// Shorthand used everywhere text is rendered.
String tr(String english) => TerraI18n.t(english);

/// Phrases the responder portal, Team and Access screens use that the website's
/// own dictionary does not cover. Kept beside the generated map so the ported
/// vocabulary stays byte-for-byte what the web build shipped.
const Map<String, String> _portalArabic = <String, String>{
  'Security portal': 'بوابة الأمن',
  'Good morning': 'صباح الخير',
  'Good afternoon': 'مساء الخير',
  'Good evening': 'مساء الخير',
  'Test alarm': 'تجربة الإنذار',
  'Siren started. Silence it when you are done.':
      'الإنذار اشتغل. اقفله لما تخلص.',
  'None': 'لا يوجد',
  'Waiting for the control room to confirm this pass.':
      'في انتظار تأكيد غرفة التحكم للتصريح.',
  'Created when a security member signs in.':
      'بيتعمل لما فرد الأمن يسجّل الدخول.',
  'Copy pass code': 'نسخ كود التصريح',
  'Pass code copied.': 'تم نسخ كود التصريح.',
  'Confirmed by': 'تم التأكيد من',
  'Declined by': 'تم الرفض من',
  'control room': 'غرفة التحكم',
  'need a response': 'محتاجة استجابة',
  'Assigned to me': 'مُسند إليّ',
  'Nothing waiting': 'مفيش حاجة منتظرة',
  'still new': 'لسه جديدة',
  'Site-wide': 'على مستوى الموقع',
  'Unread': 'غير مقروء',
  'Security team': 'فريق الأمن',
  'Your queued work': 'شغلك المنتظر',
  'All alerts': 'كل التنبيهات',
  'Nothing assigned to you': 'مفيش حاجة مُسندة إليك',
  'New assignments from the control room appear here with the camera and severity.':
      'التكليفات الجديدة من غرفة التحكم تظهر هنا بالكاميرا والخطورة.',
  'Emergency lines': 'خطوط الطوارئ',
  'All contacts': 'كل جهات الاتصال',
  'Emergency alerts': 'تنبيهات الطوارئ',
  'Open alerts': 'تنبيهات مفتوحة',
  'Every incident still open on site, highest severity first. Acknowledge, respond, or call the right line.':
      'كل حادثة لسه مفتوحة في الموقع، الأعلى خطورة الأول. أكّد أو استجب أو اتصل بالخط المناسب.',
  'No open alerts': 'مفيش تنبيهات مفتوحة',
  'Site is clear. New detections appear here immediately.':
      'الموقع آمن. أي كشف جديد يظهر هنا فورًا.',
  'My caseload': 'حالاتي',
  'Assigned incidents': 'الحوادث المُسندة',
  'Work the control room has given you. Resolving an incident closes it for everyone.':
      'الشغل اللي غرفة التحكم أسندته لك. حل الحادثة بيقفلها للكل.',
  'No incidents assigned to you': 'مفيش حوادث مُسندة إليك',
  'When an administrator assigns you an incident it shows up here with its location and severity.':
      'لما الأدمن يسندلك حادثة تظهر هنا بموقعها ودرجة خطورتها.',
  'Yours': 'لك',
  'Acknowledge': 'تأكيد',
  'Start response': 'بدء الاستجابة',
  'Resolve': 'حل',
  'Call line': 'اتصال بالخط',
  'Alerts': 'التنبيهات',
  'Call list': 'قائمة الاتصال',
  'Official emergency numbers and the team on duty. Calling always asks for confirmation first — Terra never dials on its own.':
      'أرقام الطوارئ الرسمية والفريق في الخدمة. الاتصال دايمًا بيطلب تأكيد أولًا — Terra مش بتتصل لوحدها.',
  'Team on duty': 'الفريق في الخدمة',
  'No active members': 'مفيش أعضاء نشطين',
  'An administrator can enable members on the Team page.':
      'الأدمن يقدر يفعّل الأعضاء من صفحة الفريق.',
  'Called from the security portal': 'اتصال من بوابة الأمن',
  'Inbox': 'الإشعارات',
  'Notifications': 'الإشعارات',
  'Alerts and assignments sent to you. Clearing them only removes them from this list.':
      'التنبيهات والتكليفات المرسلة لك. المسح بيشيلها من القائمة دي بس.',
  'Mark all read': 'تحديد الكل كمقروء',
  'All notifications marked as read.': 'تم تحديد كل الإشعارات كمقروءة.',
  'Clear notifications': 'مسح الإشعارات',
  'Nothing to clear.': 'مفيش حاجة تتمعسح.',
  'Notifications cleared.': 'تم مسح الإشعارات.',
  'No notifications': 'مفيش إشعارات',
  'Critical alerts and assignments addressed to you land here.':
      'التنبيهات الحرجة والتكليفات الموجهة لك توصل هنا.',
  'Mark read': 'تحديد كمقروء',
  'Open': 'فتح',
  'Clear': 'مسح',
  // Team
  'ROSTER': 'الفريق',
  'Security Team': 'فريق الأمن',
  'Members, roles and who receives emergency notifications.':
      'الأعضاء والأدوار ومين بيستلم إشعارات الطوارئ.',
  'Search by name, email, phone or role':
      'ابحث بالاسم أو الإيميل أو الرقم أو الدور',
  'Members': 'الأعضاء',
  'shown': 'ظاهر',
  'receive notifications': 'بيستلموا إشعارات',
  'No members match': 'لا يوجد أعضاء مطابقين',
  'Try another search or role filter.': 'جرّب بحث تاني أو فلتر دور مختلف.',
  'Clear filters': 'مسح الفلاتر',
  'Managing members needs an administrator role. You can still see who is on the roster.':
      'إدارة الأعضاء محتاجة دور أدمن. تقدر تشوف الفريق زي ما هو.',
  'The roster is saved on this device. Every assignment and the portal read the same list.':
      'الفريق محفوظ على الجهاز ده. التكليفات والبوابة بيقروا نفس القائمة.',
  'Read-only roster. Ask an administrator to make changes.':
      'الفريق للعرض بس. اطلب من الأدمن يعمل التغييرات.',
  'Active': 'نشط',
  'Disabled': 'معطّل',
  'Notifications on': 'الإشعارات مفعّلة',
  'Notifications off': 'الإشعارات مقفولة',
  'Edit': 'تعديل',
  'Delete': 'حذف',
  'Remove': 'إزالة',
  'Remove member?': 'إزالة العضو؟',
  'The member is removed from the roster and from assignment lists. Incidents already assigned keep their history.':
      'العضو بيتمسح من الفريق ومن قوائم التكليف. الحوادث المُسندة قبل كده بتحتفظ بسجلها.',
  'Member added to the team.': 'تمت إضافة العضو للفريق.',
  'Could not remove this member.': 'مش قادر أشيل العضو ده.',
  'Only an administrator can change the roster.':
      'الأدمن بس يقدر يغيّر الفريق.',
  'Edit member': 'تعديل عضو',
  'New member': 'عضو جديد',
  'Edit team member': 'تعديل عضو الفريق',
  'Add team member': 'إضافة عضو للفريق',
  'Only administrators can change the roster.':
      'الأدمن بس يقدر يغيّر الفريق.',
  'Full name *': 'الاسم بالكامل *',
  'Email *': 'الإيميل *',
  'Role *': 'الدور *',
  'Job title': 'المسمى الوظيفي',
  'Enter the member name.': 'اكتب اسم العضو.',
  'Enter a role.': 'اكتب الدور.',
  'Enter a valid email address.': 'اكتب إيميل صحيح.',
  'Another member already uses that email.': 'فيه عضو تاني مستخدم الإيميل ده.',
  'Emergency notifications': 'إشعارات الطوارئ',
  'Enabled for this member': 'مفعّلة للعضو ده',
  'Disabled for this member': 'مقفولة للعضو ده',
  'Member status': 'حالة العضو',
  'Active and assignable': 'نشط ويقدر يستلم تكليفات',
  'Disabled — not offered for assignment': 'معطّل — مش بيتعرض للتكليف',
  'Save changes': 'حفظ التغييرات',
  'Check the details': 'راجع البيانات',
  'Back': 'رجوع',
  // Access
  'GATE CONTROL': 'بوابة الدخول',
  'Access requests': 'طلبات الدخول',
  'Nobody enters without a confirmation. Check the pass, then approve or decline.':
      'مفيش حد بيدخل من غير تأكيد. راجع التصريح وبعدين وافق أو ارفض.',
  'waiting': 'في الانتظار',
  'Pass code · e.g. 4F7K-2Q9M': 'كود التصريح · مثال 4F7K-2Q9M',
  'No access request matches that code.': 'مفيش طلب دخول بالكود ده.',
  'Scan': 'مسح',
  'Issue a pass': 'إصدار تصريح',
  'Gate control': 'بوابة الدخول',
  'Choose the member this pass belongs to.': 'اختر العضو صاحب التصريح.',
  'Add an active member with an email before issuing a pass.':
      'ضيف عضو نشط عنده إيميل قبل إصدار تصريح.',
  'All': 'الكل',
  'Waiting': 'في الانتظار',
  'Decided': 'تم البت',
  'Access passes': 'تصاريح الدخول',
  'No access requests': 'مفيش طلبات دخول',
  'A security member who signs in appears here with a pass code to confirm.':
      'فرد الأمن اللي يسجّل الدخول يظهر هنا بكود تصريح للتأكيد.',
  'Access passes are kept on this device and are a prototype gate, not a server-side authorisation check.':
      'التصاريح محفوظة على الجهاز ده وهي بوابة تجريبية، مش تحقق صلاحيات على السيرفر.',
  'Open request': 'فتح الطلب',
  'Access request': 'طلب دخول',
  "Member's pass code": 'كود تصريح العضو',
  'Copy code': 'نسخ الكود',
  'Requested': 'وقت الطلب',
  'Status': 'الحالة',
  'Decided by': 'تم البت بواسطة',
  'Confirm this member': 'تأكيد العضو',
  'Decline': 'رفض',
  'Reissue pass': 'إعادة إصدار التصريح',
  'Close': 'إغلاق',
  'Check that the pass belongs to': 'اتأكد إن التصريح لـ',
  'Confirming lets this member into the responder portal.':
      'التأكيد بيدخل العضو ده بوابة الأمن.',
  'Confirmed. The member can show this code at the gate.':
      'تم التأكيد. العضو يعرض الكود ده على البوابة.',
  'Declined. Issue a new pass if the member should come in.':
      'تم الرفض. أصدر تصريح جديد لو العضو لازم يدخل.',
  'New pass waiting for confirmation.': 'تصريح جديد في انتظار التأكيد.',
  'Pass code copied': 'تم نسخ كود التصريح',
  // Sign in: landing, the two doors and their forms
  'RESTRICTED': 'مقيّد',
  'Terra Security shows nothing until a sign-in is confirmed. Administrators are confirmed by the backend, security members upload an ID card photo and are confirmed by the control room.':
      'Terra Security مش بتعرض حاجة قبل تأكيد تسجيل الدخول. الأدمن بيتأكد من الباك إند، وفرد الأمن بيرفع صورة بطاقته وغرفة التحكم بتأكدها.',
  'No public sign-up': 'مفيش تسجيل عام',
  'ID card required for field staff': 'بطاقة الهوية مطلوبة لفريق الميدان',
  'QR pass for every shift': 'تصريح QR لكل وردية',
  'Two doors, two checks. Choose who you are to continue.':
      'بابين وتحققين. اختار مين أنت للمتابعة.',
  'Control dashboard, cameras, team and access approvals.':
      'لوحة التحكم والكاميرات والفريق وموافقات الدخول.',
  'ID card photo, then a QR pass confirmed at the gate.':
      'صورة البطاقة، وبعدها تصريح QR بيتأكد على البوابة.',
  'No public sign-up and no entry without a confirmation. Administrators need a backend check, security members need an approved ID card and pass.':
      'مفيش تسجيل عام ومفيش دخول من غير تأكيد. الأدمن محتاج تأكيد من الباك إند، وفرد الأمن محتاج بطاقة مؤكدة وتصريح.',
  'Administrator sign-in': 'تسجيل دخول الأدمن',
  'Email and password, then a backend confirmation before the dashboard opens.':
      'الإيميل والباسورد، وبعدها تأكيد من الباك إند قبل ما لوحة التحكم تفتح.',
  'Security sign-in': 'تسجيل دخول فرد الأمن',
  'Your ID card photo is checked by the control room. You get a QR pass to show at the gate.':
      'صورة بطاقتك بتتراجع من غرفة التحكم. بتاخد تصريح QR تعرضه على البوابة.',
  'ID CARD PHOTO · REQUIRED': 'صورة البطاقة · مطلوبة',
  'The whole card, readable. The control room checks it before confirming your pass.':
      'البطاقة كاملة وواضحة. غرفة التحكم بتراجعها قبل تأكيد التصريح.',
  'Attach your ID card photo first.': 'ارفق صورة بطاقتك الأول.',
  'That file could not be read. Check the path and try again.':
      'مش قادر أقرأ الملف ده. راجع المسار وجرّب تاني.',
  'Photo file path': 'مسار ملف الصورة',
  'Read photo': 'قراءة الصورة',
  'Flutter has no photo picker without a package: type the path of the ID card image on this device.':
      'Flutter مفيش فيه اختيار صور من غير باكدج: اكتب مسار صورة البطاقة على الجهاز ده.',
  'ID CARD ATTACHED': 'البطاقة مرفقة',
  'Back to the two doors': 'رجوع للبابين',
  'This account is a security member. Use the Security member door.':
      'الحساب ده لفرد أمن. استخدم باب فرد الأمن.',
  'This account is an administrator. Use the Administrator door.':
      'الحساب ده للأدمن. استخدم باب الأدمن.',
  'Continue': 'متابعة',
  'Email address': 'الإيميل',
  'Show password': 'إظهار الباسورد',
  'DEMO ACCOUNTS · terra123': 'حسابات تجريبية · terra123',
  'Tap an account to fill the form. Used only when the admin API is offline.':
      'دوس على الحساب يملا الفورم. بتُستخدم بس لما الـ API يكون مش شغال.',
  'Hide password': 'إخفاء الباسورد',
  'Could not sign in': 'مش قادر أسجّل الدخول',
  // Shell
  'Shift': 'الوردية',
  'Assigned': 'المُسند',
  'Contacts': 'جهات الاتصال',
  'Responder': 'فرد الأمن',
  'Workspace': 'مساحة العمل',
  'Operations': 'العمليات',
  'Account': 'الحساب',
  'Dashboard': 'لوحة التحكم',
  'Cameras': 'الكاميرات',
  'Map': 'الخريطة',
  'Site map': 'خريطة الموقع',
  'AI detection': 'كشف الذكاء الاصطناعي',
  'Emergency center': 'مركز الطوارئ',
  'Emergency': 'الطوارئ',
  'Analytics': 'التحليلات',
  'Incident history': 'سجل الحوادث',
  'Emergency contacts': 'جهات اتصال الطوارئ',
  'Maintenance': 'الصيانة',
  'Profile and roles': 'الملف والأدوار',
  'System settings': 'إعدادات النظام',
  'Sign out': 'تسجيل الخروج',
  'Switch to light theme': 'التحويل للوضع الفاتح',
  'Switch to dark theme': 'التحويل للوضع الداكن',
  'Switch to English': 'التحويل للإنجليزية',
  'العربية': 'العربية',
  'Language': 'اللغة',
  'Open menu': 'فتح القائمة',
  'Close menu': 'إغلاق القائمة',
};
