/// Arabic for the phrases the ported screens render.
///
/// [uiArabic] holds whole strings (title, label, hint, message, help text).
/// [phraseParts] holds the static fragments of strings that are stitched
/// together at runtime around a value, so `19 of 24 cameras` becomes
/// `19 من 24 كاميرا` without touching the value. Longest fragments come first
/// so a shorter one never eats part of a longer match.
///
/// The product name (Terra / Terra Security) is deliberately absent: it stays
/// as-is in both languages, and so do numbers, codes and emails.

const Map<String, String> uiArabic = <String, String>{
  // Demo data: incident messages, camera names, notes
  'Person motionless on the floor beside the meeting table.':
      'شخص ساقط بلا حركة على الأرض جنب طاولة الاجتماعات.',
  'Two people circling parked vehicles, one testing door handles.':
      'شخصين بيلفّوا حوالين العربيات الواقفة، واحد بيجرّب مقابض الأبواب.',
  'Motion after hours near the reception desk.':
      'حركة بعد ساعات العمل قرب مكتب الاستقبال.',
  'Camera view obscured for 40 seconds.': 'رؤية الكاميرا اتحجبت لمدة 40 ثانية.',
  'Door held open beyond the 30 second threshold.':
      'الباب فضل مفتوح أكتر من حد الـ 30 ثانية.',
  'Repeated lift calls from an empty lobby.':
      'نداءات متكررة للأسانسير من لوبي فاضي.',
  'Rooftop camera shifted during high wind.':
      'كاميرا السطح اتحركت بسبب الرياح الشديدة.',
  'Pool edge motion outside opening hours.':
      'حركة عند حافة المسبح خارج ساعات العمل.',
  'Tailgating through the south turnstile.':
      'دخول شخص ورا شخص من بوابة الجنوب.',
  'Movement in the suite corridor after midnight.':
      'حركة في كوريدور الأجنحة بعد نص الليل.',
  'Fire alert raised': 'تم رفع تنبيه حريق',
  'Round 04 completed': 'تم إنهاء الجولة 04',
  'Motion cleared': 'اتأكد إن مفيش حركة',
  'Update posted': 'تم نشر تحديث',
  'Service yard flagged': 'تم تعليم ساحة الخدمة',
  'Snapshot sync': 'مزامنة الصور',
  'Reception, turnstiles, main doors':
      'الاستقبال والبوابات والأبواب الرئيسية',
  'Elevator bank, east corridor, service':
      'المصاعد والكوريدور الشرقي والخدمات',
  'Level 1 deck and vehicle ramp': 'الدور الأول ومنحدر العربيات',
  'Gym, pool edge, restaurant terrace': 'الجيم وحافة المسبح وتراس المطعم',
  'Meeting rooms and suite lift lobby':
      'قاعات الاجتماعات ولوبي أسانسير الأجنحة',
  'Terrace, plant room, boiler intake': 'التراس وغرفة المعدات ومدخل الغلاية',
  'Gym': 'الجيم',
  'Pool edge': 'حافة المسبح',
  'Suite lobby': 'لوبي الأجنحة',
  'Deck A': 'الدور A',
  'Deck B': 'الدور B',
  'Ramp': 'المنحدر',
  'Stair core': 'قلب السلالم',
  'Lift head': 'غرفة الأسانسير',
  'Vent bank': 'مجمع التهوية',
  'Tank room': 'غرفة الخزانات',
  'Critical: smoke signature': 'حرج: بصمة دخان',
  'CAM-14 Plant room reported a possible fire signature.':
      'CAM-14 غرفة المعدات بلّغت عن احتمال حريق.',
  'Intrusion after hours': 'تسلل بعد ساعات العمل',
  'CAM-07 Parking ramp detected a person on foot.':
      'CAM-07 منحدر الجراج كشف شخص ماشي على رجله.',
  'Maintenance request opened': 'تم فتح طلب صيانة',
  'CAM-14 reported a connection failure. Assigned to JT.':
      'CAM-14 بلّغت عن انقطاع الاتصال. تم الإسناد إلى JT.',
  'Camera housing loose': 'جسم الكاميرا غير محكم',
  'CAM-08 Service yard was flagged for a housing refit.':
      'CAM-08 ساحة الخدمة اتعلم عليها لتغيير جسم الكاميرا.',
  'INC-1047 Parking deck A closed by AM.':
      'INC-1047 جراج الدور A اتقفل بواسطة AM.',
  'Shift note posted': 'تم نشر ملاحظة الوردية',
  'Lift maintenance until 06:00. Use the east stairs.':
      'صيانة الأسانسير لحد 06:00. استخدم سلالم الشرق.',
  'Role changed': 'تم تغيير الدور',
  'Jo Tan was moved to the Viewer role by an admin.':
      'Jo Tan اتنقل لدور المشاهدة بواسطة الأدمن.',
  'Snapshot sync completed': 'تم إنهاء مزامنة الصور',
  '12 of 14 cameras uploaded a still in the last minute.':
      '12 من 14 كاميرا رفعت صورة ثابتة في الدقيقة الأخيرة.',
  'No heartbeat since 02:10. Power supply under test.':
      'مفيش نبضة من 02:10. مصدر الكهرباء تحت الاختبار.',
  'Housing loose after cleaning. View angle shifted.':
      'الجسم غير محكم بعد التنظيف. زاوية الرؤية اتغيرت.',
  'Frame stuck on the same still for six minutes.':
      'الصورة واقفة على نفس اللقطة لمدة ست دقايق.',
  'Bracket moved in high wind, horizon tilted.':
      'الحامل اتحرك بسبب الرياح والأفق مايل.',
  'Stills arriving 3 minutes apart during peak hours.':
      'الصور بتوصل كل 3 دقايق في ساعات الذروة.',
  'Dropped offline twice during the night shift.':
      'خرجت من الاتصال مرتين في وردية الليل.',
  'Crime, intrusion or immediate threat':
      'جريمة أو تسلل أو تهديد فوري',
  'Injury, collapse or medical emergency':
      'إصابة أو إغماء أو طارئ طبي',
  'Fire, smoke, rescue and civil protection':
      'حريق أو دخان أو إنقاذ وحماية مدنية',
  'Gas leak, smell of gas or damaged line':
      'تسريب غاز أو ريحة غاز أو خط تالف',
  'Site security team - non-emergency assistance':
      'فريق أمن الموقع - مساعدة غير طارئة',

  // Emergency lines
  'Default emergency line': 'خط الطوارئ الافتراضي',
  'No number is saved for this service.': 'مفيش رقم محفوظ للخدمة دي.',
  'On-site lines and the official emergency numbers.':
      'الخطوط الداخلية والأرقام الرسمية للطوارئ.',
  'Add contact': 'إضافة جهة اتصال',
  'Call now': 'اتصل دلوقتي',
  'Calling is your decision. Call Now opens the phone dialer with the number filled in - the app never places a call by itself.':
      'الاتصال قرارك. زر اتصل دلوقتي بيفتح تطبيق الاتصال والرقم جاهز - التطبيق مش بيتصل لوحده.',
  'Saved on this device. The FastAPI backend has matching /api/v1/contacts routes for a shared deployment.':
      'محفوظ على الجهاز ده. الباك إند FastAPI فيه مسارات /api/v1/contacts مطابقة للنشر المشترك.',
  'e.g. Police': 'مثال: الشرطة',
  'e.g. 122': 'مثال: 122',
  'Short guidance for the operator': 'إرشاد قصير للمشغّل',
  'Could not save the contact': 'مش قادر أحفظ جهة الاتصال',
  'Emergency lines': 'خطوط الطوارئ',

  // Control room activity
  'Team member added': 'تمت إضافة عضو للفريق',
  'Session started': 'بدأت الجلسة',
  'Settings updated': 'تم تحديث الإعدادات',
  'Emergency and security contact numbers were changed.':
      'أرقام الطوارئ والأمن اتغيرت.',
  'Incident assigned': 'تم إسناد الحادثة',
  'Camera record updated': 'تم تحديث بيانات الكاميرا',

  // Sheets: sites, shift log, camera inspector, incidents, maintenance
  'Sites': 'المواقع',
  'Switch site': 'تبديل الموقع',
  'Demo data is the same for every site.':
      'بيانات العرض التجريبي نفسها لكل موقع.',
  'Everything the cameras detected, newest first.':
      'كل اللي الكاميرات كشفته، الأحدث الأول.',
  'Nothing to review': 'مفيش حاجة للمراجعة',
  'Your site has no alerts right now.': 'موقعك مفيش فيه تنبيهات دلوقتي.',
  'Shift log': 'سجل الوردية',
  'Newest first. Updates every time you take an action.':
      'الأحدث الأول. بيتحدث كل مرة تعمل إجراء.',
  'Camera inspector': 'فاحص الكاميرا',
  'Last captured frame': 'آخر لقطة',
  'Stills only - nothing here is a live stream.':
      'صور ثابتة بس - مفيش بث مباشر هنا.',
  'Camera not found': 'الكاميرا غير موجودة',
  'It may have been removed from the site.': 'يمكن اتشالت من الموقع.',
  'Static snapshot - not live video. This is the newest frame the camera uploaded.':
      'صورة ثابتة - مش فيديو مباشر. دي أحدث لقطة رفعتها الكاميرا.',
  'Building location': 'موقع المبنى',
  'Last image': 'آخر صورة',
  'Timestamp': 'الوقت',
  'Edit camera record': 'تعديل بيانات الكاميرا',
  'Calls are logged in the activity feed. Only use this for a real emergency - if you are unsure, use "Call for assist" instead.':
      'المكالمات بتتسجل في سجل النشاط. استخدمها للطوارئ الحقيقية بس - لو مش متأكد استخدم "اطلب مساعدة" بدلها.',
  'Done': 'تم',
  'Reach someone': 'تواصل مع حد',
  'Pick the line you need. Emergency calls are always confirmed first.':
      'اختار الخط اللي محتاجه. مكالمات الطوارئ دايمًا بتتأكد الأول.',
  'Front desk': 'مكتب الاستقبال',
  'Send a note instead of calling': 'ابعت ملاحظة بدل الاتصال',
  'Shift note': 'ملاحظة الوردية',
  'Send an update': 'إرسال تحديث',
  'Everyone on the current shift sees this in the activity feed.':
      'كل اللي في الوردية الحالية بيشوف ده في سجل النشاط.',
  'What should the team know?': 'إيه اللي لازم الفريق يعرفه؟',
  'Post update': 'نشر التحديث',
  'Notes are stored in the demo state only. Wire postUpdate() to your API to make them real.':
      'الملاحظات متخزنة في حالة العرض التجريبي بس. اربط postUpdate() بالـ API بتاعتك عشان تبقى حقيقية.',
  'Incident record': 'سجل الحادثة',
  'Incident detail': 'تفاصيل الحادثة',
  'Everything the site recorded, and what was done about it.':
      'كل اللي الموقع سجله، وإيه اللي اتعمل بشأنه.',
  'Incident not found': 'الحادثة غير موجودة',
  'It may have been removed from the log.': 'يمكن اتشالت من السجل.',
  'Assigned operator': 'المشغّل المُسند',
  'Age': 'المدة',
  'Viewer role: read-only. Acknowledge, resolve, assign and call actions need a Security Operator or Admin.':
      'دور المشاهدة: قراءة فقط. الإقرار والحل والإسناد والاتصال محتاجين مشغّل أمن أو أدمن.',
  'Incident records live in the demo state on this device. Connect a backend to make them permanent.':
      'سجلات الحوادث محفوظة في حالة العرض التجريبي على الجهاز. وصّل باك إند عشان تبقى دائمة.',
  'Dispatch': 'الإرسال',
  'Assign team member': 'إسناد عضو من الفريق',
  'Unassign': 'إلغاء الإسناد',
  'Close incident': 'إغلاق الحادثة',
  'Resolve incident': 'حل الحادثة',
  'The note is stored on the incident and included in the CSV export.':
      'الملاحظة بتتحفظ على الحادثة وبتتضمن في تصدير CSV.',
  'What did you find, and what did you do?': 'لقيت إيه، وعملت إيه؟',
  'Mark resolved': 'تحديد كمحلولة',
  'New maintenance request': 'طلب صيانة جديد',
  'Record the fault, the camera and the report time. Technicians update it later.':
      'سجّل العطل والكاميرا ووقت البلاغ. الفنيين بيحدّثوه بعد كده.',
  'What did you see, and when did it start?': 'شوفت إيه، وامتى بدأ؟',
  'Initials or name, e.g. JT': 'الحروف الأولى أو الاسم، مثال JT',
  'The report is timestamped when you submit it and appears in the Pending list with the camera flagged.':
      'البلاغ بياخد وقت الإرسال ويظهر في قائمة الانتظار والكاميرا معلّمة.',
  'Create request': 'إنشاء الطلب',
  'Maintenance record': 'سجل الصيانة',
  'Request detail': 'تفاصيل الطلب',
  'Report time, status, technician and notes.':
      'وقت البلاغ والحالة والفني والملاحظات.',
  'Request not found': 'الطلب غير موجود',
  'It may have been removed from the list.': 'يمكن اتشال من القائمة.',
  'Reported by': 'بلّغ بواسطة',
  'Report created': 'تم إنشاء البلاغ',
  'Technician': 'الفني',
  'Start work': 'بدء العمل',
  'Mark completed': 'تحديد كمكتمل',
  'Close request': 'إغلاق الطلب',
  'Complete maintenance': 'إنهاء الصيانة',
  'The notes are stored on the request and kept in history.':
      'الملاحظات بتتحفظ على الطلب وبتفضل في السجل.',
  'Initials or name': 'الحروف الأولى أو الاسم',
  'What was fixed, and how was it verified?':
      'إيه اللي اتصلح، وإزاي اتأكدت منه؟',
  'Quick action': 'إجراء سريع',
  'Raise an emergency incident': 'تسجيل حادثة طوارئ',
  'This records an incident in the log. It does not call anybody - use the confirmed call sheet for that.':
      'ده بيسجل حادثة في السجل. مش بيتصل بحد - استخدم شاشة الاتصال المؤكدة لذلك.',
  'Short factual description for the log': 'وصف قصير وواقعي للسجل',
  'Creating an incident never dials a number. Emergency calls always go through the confirmation sheet.':
      'تسجيل الحادثة مش بيعمل مكالمة. مكالمات الطوارئ دايمًا بتمر على شاشة التأكيد.',
  'Display name and resolution. Changes are demo state only.':
      'اسم العرض والحل. التغييرات في حالة العرض التجريبي بس.',
  'Save camera': 'حفظ الكاميرا',

  // AI detection
  'Detection capabilities': 'قدرات الكشف',
  'Python backend': 'باك إند Python',
  'Test an image': 'اختبار صورة',
  'AI detections require a Python backend. No model runs here.':
      'كشف الذكاء الاصطناعي محتاج باك إند Python. مفيش موديل بيعمل هنا.',
  'person': 'شخص',
  'motion': 'حركة',
  'vehicle': 'عربية',
  'Backend answered, but /health did not return JSON.':
      'الباك إند رد، بس /health مرجعش JSON.',
  'object': 'كائن',

  // Analytics
  'Daily incidents': 'حوادث اليوم',
  'Since midnight': 'من نص الليل',
  'Weekly incidents': 'حوادث الأسبوع',
  'Monthly incidents': 'حوادث الشهر',
  'Resolution rate': 'نسبة الحل',
  'Mean time to resolve': 'متوسط وقت الحل',
  'From logged to resolved': 'من التسجيل للحل',
  'Camera uptime': 'زمن تشغيل الكاميرات',
  'Incident trend': 'اتجاه الحوادث',
  'Incident categories': 'أنواع الحوادث',
  'All logged incidents': 'كل الحوادث المسجلة',
  'Estimated demo heuristic': 'تقدير تقريبي للعرض التجريبي',
  'Most active cameras': 'أكتر الكاميرات نشاط',
  'No incidents in range': 'مفيش حوادث في الفترة',
  'No camera raised an incident in this window.':
      'مفيش كاميرا سجلت حادثة في الفترة دي.',
  'Most problematic cameras': 'أكتر الكاميرات مشاكل',
  'Incidents + maintenance weight': 'وزن الحوادث + الصيانة',
  'Nothing flagged': 'مفيش حاجة معلّمة',
  'No camera needed attention in this window.':
      'مفيش كاميرا احتاجت انتباه في الفترة دي.',
  'Security performance overview': 'نظرة عامة على أداء الأمن',
  'Incidents resolved': 'حوادث تم حلها',
  'Incidents acknowledged': 'حوادث تم الإقرار بها',
  'Camera availability': 'توفر الكاميرات',
  'Export reports': 'تصدير التقارير',
  'CSV downloads generated from the same records the charts use.':
      'تنزيلات CSV من نفس السجلات اللي الرسوم بتستخدمها.',
  'Analytics CSV': 'CSV التحليلات',
  'Incident CSV': 'CSV الحوادث',
  'Uptime is an estimated heuristic over the demo data, not a vendor SLA. Export is real CSV.':
      'زمن التشغيل تقدير تقريبي على بيانات العرض التجريبي، مش اتفاقية مستوى خدمة. التصدير CSV حقيقي.',
  'Below 60%': 'أقل من 60%',

  // Cameras / dashboard
  'Try another floor or status, or clear the search.':
      'جرّب طابق أو حالة تانية، أو امسح البحث.',
  'Stills refresh from the local demo dataset.':
      'الصور الثابتة بتتحدث من بيانات العرض التجريبي المحلية.',
  'Site statistics': 'إحصاءات الموقع',
  'No incidents': 'مفيش حوادث',
  'The site is quiet. Incidents appear here the moment a camera picks something up.':
      'الموقع هادي. الحوادث بتظهر هنا أول ما كاميرا تكتشف حاجة.',
  'Demo dataset. Swipe left or right to change page.':
      'بيانات تجريبية. اسحب يمين أو شمال لتغيير الصفحة.',

  // Incident detail / history / list
  'Incident ID': 'رقم الحادثة',
  'Assigned member': 'العضو المُسند',
  'Response time': 'وقت الاستجابة',
  'Resolved at': 'وقت الحل',
  'No evidence image': 'مفيش صورة دليل',
  'The camera on this record is not in the registry, so no still can be shown.':
      'الكاميرا في السجل ده مش موجودة في السجل الأساسي، فمفيش صورة تتعرض.',
  'Open camera record': 'فتح سجل الكاميرا',
  'Incident images are stored by the backend evidence endpoint. Until it is connected, no file is attached to this record.':
      'صور الحوادث بتتخزن في endpoint الأدلة على الباك إند. لحد ما يتوصل، مفيش ملف مرفق بالسجل ده.',
  'Read-only role. Acknowledging, assigning, moving to in progress and resolving need a Security Operator or Admin.':
      'دور قراءة فقط. الإقرار والإسناد والنقل لقيد التنفيذ والحل محتاجين مشغّل أمن أو أدمن.',
  'Mark in progress': 'تحديد كقيد التنفيذ',
  'Assign member': 'إسناد عضو',
  'Call emergency line': 'اتصال بخط الطوارئ',
  'Workflow changes are saved on this device and survive a reload. Shared multi-device storage is provided by the prepared backend API.':
      'تغييرات سير العمل بتتحفظ على الجهاز ده وبتفضل بعد إعادة التحميل. التخزين المشترك بين الأجهزة متوفر من الباك إند الجاهز.',
  'Detected': 'تم الكشف',
  'Search id, camera, location, assignee...':
      'ابحث بالرقم أو الكاميرا أو الموقع أو المُسند...',
  'No incidents match': 'مفيش حوادث مطابقة',
  'Widen the date range or clear a filter to see older records.':
      'وسّع نطاق التاريخ أو امسح فلتر عشان تشوف سجلات أقدم.',
  'No updates yet': 'مفيش تحديثات لسه',
  'Acknowledgements, assignments and status changes appear here.':
      'الإقرارات والإسنادات وتغييرات الحالة بتظهر هنا.',
  'Nothing to show': 'مفيش حاجة تتعرض',
  'No incident matches this filter.': 'مفيش حادثة مطابقة للفلتر ده.',
  'Workflow changes are saved on this device. Export is real CSV.':
      'تغييرات سير العمل بتتحفظ على الجهاز ده. التصدير CSV حقيقي.',

  // Sign in
  'ADMINISTRATOR': 'الأدمن',
  'SECURITY MEMBER': 'فرد الأمن',
  'Your password': 'الباسورد بتاعك',

  // Maintenance
  'New request': 'طلب جديد',
  'Open cameras': 'الكاميرات المفتوحة',
  'Search request, camera, fault or technician':
      'ابحث بالطلب أو الكاميرا أو العطل أو الفني',
  'All requests': 'كل الطلبات',
  'Any fault': 'أي عطل',
  'No requests': 'مفيش طلبات',
  'Nothing matches this filter. New requests appear here the moment they are created.':
      'مفيش حاجة مطابقة للفلتر. الطلبات الجديدة بتظهر هنا أول ما تتعمل.',
  'Maintenance records are demo state. Technician notes and status changes are kept for this session only.':
      'سجلات الصيانة حالة تجريبية. ملاحظات الفني وتغييرات الحالة بتتحفظ للجلسة دي بس.',

  // Notifications
  'Alerts raised by incidents, escalations and assignments.':
      'تنبيهات من الحوادث والتصعيد والتكليفات.',
  'Clear all': 'مسح الكل',
  'In-app history. Desktop alerts fire only when you enable them.':
      'سجل داخل التطبيق. تنبيهات سطح المكتب بتشتغل بس لما تفعّلها.',
  'Any severity': 'أي خطورة',
  'No notification matches this filter.': 'مفيش إشعار مطابق للفلتر ده.',
  'Realtime delivery': 'التوصيل الفوري',
  'Desktop alerts': 'تنبيهات سطح المكتب',
  'Device push (FCM)': 'إشعارات الجهاز (FCM)',

  // Profile
  'Not signed in': 'مش مسجل دخول',
  'Sign in to see your profile.': 'سجّل الدخول عشان تشوف ملفك.',
  'Profile': 'الملف الشخصي',
  'Permissions': 'الصلاحيات',
  'Appearance': 'المظهر',
  'Theme': 'الثيم',
  'The same Terra palette in a dark control room or a daylight console. The choice lasts for this session.':
      'نفس ألوان Terra في غرفة تحكم داكنة أو كونسول نهاري. الاختيار بيفضل للجلسة دي.',
  'Dark': 'داكن',
  'Light': 'فاتح',
  'Session and security': 'الجلسة والأمان',
  'In-memory session': 'جلسة في الذاكرة',
  'No stored credentials': 'مفيش بيانات دخول محفوظة',
  'Backend required': 'الباك إند مطلوب',
  'Sign out?': 'تسجيل الخروج؟',
  'The demo session ends and you return to the sign-in screen.':
      'الجلسة التجريبية بتنتهي وترجع لشاشة تسجيل الدخول.',
  'Roles are checked in the UI and again in the state layer, so a hidden button is never the only protection.':
      'الأدوار بتتراجع في الواجهة وفي طبقة الحالة كمان، فزر مخفي مش الحماية الوحيدة.',

  // Settings
  'Settings': 'الإعدادات',
  'Admin only': 'للأدمن فقط',
  'System settings and user management require the Admin role.':
      'إعدادات النظام وإدارة المستخدمين محتاجة دور الأدمن.',
  'Users': 'المستخدمين',
  'Site': 'الموقع',
  'Site name': 'اسم الموقع',
  'The four national lines are managed on their own page, together with the site security team. Call Now opens the dialer - nothing is dialled automatically.':
      'الخطوط الوطنية الأربعة بتتدار في صفحة لوحدها مع فريق أمن الموقع. زر اتصل دلوقتي بيفتح الاتصال - مفيش اتصال تلقائي.',
  'Manage emergency contacts': 'إدارة جهات اتصال الطوارئ',
  'In-app notifications': 'إشعارات داخل التطبيق',
  'Records incidents and maintenance inside the app.':
      'بيسجل الحوادث والصيانة جوه التطبيق.',
  'Realtime (Server-Sent Events)': 'فوري (Server-Sent Events)',
  'Connect': 'اتصال',
  'Disconnect': 'قطع الاتصال',
  'Push notifications are not integrated. The stream only carries events while the app stays open, and no delivery is claimed until the status says Connected.':
      'إشعارات الدفع مش مدمجة. البث بينقل أحداث بس طول ما التطبيق مفتوح، ومفيش تسليم مؤكد لحد ما الحالة تقول متصل.',
  'Backend connection': 'اتصال الباك إند',
  'The API layer is prepared for FastAPI. Checking the connection only reads /health; no demo data is sent or replaced.':
      'طبقة الـ API جاهزة لـ FastAPI. فحص الاتصال بيقرأ /health بس؛ مفيش بيانات تجريبية بتتبعت أو بتتغير.',
  'Save settings': 'حفظ الإعدادات',
  'Settings are session-only demo state. Connect your backend to persist them.':
      'الإعدادات حالة تجريبية للجلسة بس. وصّل الباك إند عشان تتحفظ.',
  'Users and roles': 'المستخدمين والأدوار',
  'Admins manage users and settings. Security Operators monitor cameras, handle alerts, create incidents and submit maintenance. Viewers can only read.':
      'الأدمن بيدير المستخدمين والإعدادات. مشغّلي الأمن بيراقبوا الكاميرات ويتعاملوا مع التنبيهات ويعملوا حوادث ويقدموا صيانة. المشاهدين بيقروا بس.',
  'User list unavailable': 'قائمة المستخدمين غير متاحة',
  'Accounts live in the backend database and every role change is re-checked server-side. Only administrators can sign in to this console; team members receive app notifications.':
      'الحسابات في قاعدة بيانات الباك إند وكل تغيير دور بيتراجع على السيرفر. الأدمن بس بيسجلوا في الكونسول ده؛ أعضاء الفريق بيستلموا إشعارات في التطبيق.',

  // Site map
  'No floor plans': 'مفيش مخططات طوابق',
  'Add a blueprint to show the site map.': 'ضيف مخطط عشان تظهر خريطة الموقع.',
  'No sections on this floor': 'مفيش أقسام في الطابق ده',
  'Every camera on the map is still tappable.':
      'كل كاميرا على الخريطة لسه ممكن تتضغط.',
  'Schematic floor plans - illustrative, not architectural.':
      'مخططات توضيحية - للشرح مش معمارية.',

  // Team
  'e.g. Security member': 'مثال: فرد أمن',

  // Alarm panel
  'Alarm sound unavailable on this build': 'صوت الإنذار مش متاح في النسخة دي',
  'The siren runs in the web console. Incidents still raise in-app and desktop alerts here.':
      'الإنذار بيشتغل في نسخة الويب. الحوادث لسه بترفع تنبيهات داخل التطبيق وعلى سطح المكتب.',
  'Siren': 'الإنذار',
  'Silence alarm': 'إسكات الإنذار',
  'Emergency alarm': 'إنذار الطوارئ',
  'Test siren': 'تجربة الإنذار',
  'Turn off': 'إيقاف',

  // Backend status
  'FastAPI backend': 'باك إند FastAPI',
  'Check connection': 'فحص الاتصال',

  // Command palette
  'Search the site': 'ابحث في الموقع',
  'Camera, zone, id or alert': 'كاميرا أو منطقة أو رقم أو تنبيه',
  'Jump to': 'انتقل إلى',
  'Zones': 'المناطق',
  'Nothing matched': 'مفيش نتائج مطابقة',
  'Try a camera id like CAM-04, a zone name, or a word from an alert.':
      'جرّب رقم كاميرا زي CAM-04، أو اسم منطقة، أو كلمة من تنبيه.',
  'Searches the cameras, alerts and zones loaded on this device. Nothing leaves the app.':
      'بيبحث في الكاميرات والتنبيهات والمناطق المحملة على الجهاز. مفيش حاجة بتخرج من التطبيق.',

  // Shared widgets
  'Details': 'التفاصيل',
  'View': 'عرض',

  // Demo site vocabulary
  'Core': 'القلب',
  'Service': 'الخدمات',
  'Leisure': 'الترفيه',
  'Dining': 'المطاعم',
  'Meetings': 'الاجتماعات',
  'Suites': 'الأجنحة',
  'Vehicle ramp': 'منحدر العربيات',
  'Parking deck A': 'جراج الدور A',
  'Rooftop terrace': 'تراس السطح',
  'Gym and leisure': 'الجيم والترفيه',
  'Suite corridor': 'كوريدور الأجنحة',
  'Suite lift lobby': 'لوبي أسانسير الأجنحة',
  'Housing loose after cleaning - ticket #4821':
      'الجسم غير محكم بعد التنظيف - تذكرة #4821',
  'Housing refit booked for 06:00': 'تغيير الجسم محجوز الساعة 06:00',
  'No heartbeat since 02:10': 'مفيش نبضة من 02:10',
  'Power supply under test': 'مصدر الكهرباء تحت الاختبار',
  'Security walked the deck. Couple waiting for a lift, no damage found.':
      'الأمن لفّ الجراج. شخصين مستنيين الأسانسير، مفيش أي تلفيات.',
  'Cleaning crew arriving early. Verified against the rota.':
      'فريق التنظيف وصل بدري. اتأكدنا من جدول الورديات.',
  'Terrace umbrella moved in the wind. View restored.':
      'شمسية التراس اتحركت بسبب الرياح. الرؤية رجعت طبيعية.',
  'Delivery driver propping the door. Rebriefed on access rules.':
      'سواق التوصيل كان ساند الباب. اتشرحله قواعد الدخول تاني.',
  'Sticky call button on car 2. Logged with the lift contractor.':
      'زرار نداء الكابينة 2 معلّق. اتسجل مع مقاول الأسانسير.',
  'Bracket retorqued, view realigned and verified.':
      'الحامل اتشد والرؤية اتعايرت واتأكدت.',
  'Pool cleaner on site. Contractor badge checked.':
      'عامل تنظيف المسبح موجود. بطاقة المقاول اتفحصت.',
  'Staff member badged in a visitor. Coaching note issued.':
      'عضو من الفريق دخل زائر ببطاقته. اتسجلت ملاحظة توجيه.',
  'Guest returning late. Identity confirmed at the desk.':
      'ضيف رجع متأخر. الهوية اتأكدت في الاستقبال.',
  'CAM-14 Plant room - smoke signature':
      'CAM-14 غرفة المعدات - بصمة دخان',
  'Night shift - 14 cameras checked': 'وردية الليل - تم فحص 14 كاميرا',
  'CAM-04 East corridor - staff member':
      'CAM-04 الكوريدور الشرقي - عضو من الفريق',
  'Lift maintenance until 06:00': 'صيانة الأسانسير لحد 06:00',
  'Camera housing loose - ticket #4821':
      'جسم الكاميرا غير محكم - تذكرة #4821',
  '14 camera stills refreshed': 'تم تحديث 14 صورة كاميرا',
  'Night supervisor': 'مشرف الليل',
  'Site engineer': 'مهندس الموقع',
  'Seen by the control room.': 'شوهدت من غرفة التحكم.',
  'Pulled the PSU. Replacement ordered, ETA 14:00.':
      'تم فصل وحدة الكهرباء. اتطلب بديل، الوصول المتوقع 14:00.',
  'Encoder restarted, stream verified for 20 minutes.':
      'أُعيد تشغيل الإنكودر، وتم التحقق من البث لمدة 20 دقيقة.',
  'Bracket retorqued, view realigned and signed off.':
      'الحامل اتشد والرؤية اتعايرت واتعتمدت.',
  'Switch port flapping. Moved to port 18 and tested.':
      'منفذ السويتش متقطع. اتنقل للمنفذ 18 واتجرب.',
  'Cable crimp replaced at the ceiling box.':
      'طرف الكابل اتغير في علبة السقف.',
  'Requested from the dashboard quick actions':
      'مطلوب من الإجراءات السريعة في لوحة التحكم',
  'Requested from the dashboard assist panel':
      'مطلوب من لوحة المساعدة في لوحة التحكم',
  'Incident is still active.': 'الحادثة لسه نشطة.',
  'The session lives in the app only. A page reload signs you out.':
      'الجلسة في التطبيق بس. إعادة تحميل الصفحة بتسجّلك خروج.',
  'No password or password hash is written to localStorage, cookies or disk.':
      'مفيش باسورد أو هاش بيتكتب في localStorage أو الكوكيز أو القرص.',
  'Frontend checks are not production security. Connect the contract in services/auth_service.dart.':
      'فحوصات الواجهة مش أمان إنتاجي. وصّل العقد في services/auth_service.dart.',
  'SECURITY': 'الأمن',

  // Activity, toasts and validation messages
  'Camera inspect opened': 'تم فتح فحص الكاميرا',
  'Leisure and dining': 'الترفيه والمطاعم',
  'Meetings and suites': 'الاجتماعات والأجنحة',
  'Rooftop and plant': 'السطح والمعدات',
  'Civil Protection / Fire': 'الحماية المدنية / المطافئ',
  'Site security team': 'فريق أمن الموقع',
  'Responder session. Your access pass, assignments and notifications are read from the same incident queue the control room uses.':
      'جلسة فرد أمن. تصريح الدخول والتكليفات والإشعارات بتتقري من نفس قائمة الحوادث اللي غرفة التحكم بتستخدمها.',
  'Team member updated': 'تم تحديث عضو الفريق',
  'Team member removed': 'تمت إزالة عضو الفريق',
  'Access pass issued': 'تم إصدار تصريح دخول',
  'Access pass reissued': 'تم إعادة إصدار التصريح',
  'Session restored': 'تم استعادة الجلسة',
  'No role': 'بدون دور',
  'Sign-in failed.': 'فشل تسجيل الدخول.',
  'Signed out': 'تم تسجيل الخروج',
  'Role updated': 'تم تحديث الدور',
  'Account enabled': 'تم تفعيل الحساب',
  'System settings updated': 'تم تحديث إعدادات النظام',
  'Server notification': 'إشعار من السيرفر',
  'medium': 'متوسطة',
  'Camera data reloaded': 'تم تحديث بيانات الكاميرات',
  'Frame requested': 'تم طلب لقطة',
  'Incident log reset': 'تم تصفير سجل الحوادث',
  'Alert acknowledged': 'تم الإقرار بالتنبيه',
  'Resolved by operator': 'تم الحل بواسطة المشغّل',
  'Incident reopened': 'تم إعادة فتح الحادثة',
  'Removed the assigned member.': 'تمت إزالة العضو المُسند.',
  'All alerts acknowledged': 'تم الإقرار بكل التنبيهات',
  'Queue cleared': 'تم تفريغ القائمة',
  'Unknown camera': 'كاميرا غير معروفة',
  'Incident raised': 'تم تسجيل حادثة',
  'Reported by operator': 'بلّغ المشغّل',
  'Camera updated': 'تم تحديث الكاميرا',
  'Emergency contact added': 'تمت إضافة جهة اتصال طوارئ',
  'Emergency contact updated': 'تم تحديث جهة اتصال الطوارئ',
  'Alarm armed. A critical or high emergency will sound the siren.':
      'الإنذار جاهز. أي طارئ حرج أو عالي هيشغّل الصفارة.',
  'Alarm stopped. The alert is no longer open.':
      'الإنذار وقف. التنبيه مابقاش مفتوح.',
  'The native siren is not in this build, so the system beep is used instead.':
      'الصفارة الأصلية مش موجودة في النسخة دي، فهيشتغل صوت النظام بدالها.',
  'The browser blocked audio playback.': 'المتصفح منع تشغيل الصوت.',
  'The alarm did not start.': 'الإنذار مشتغلش.',
  'configured': 'مُعدّ',
  'No reason was returned.': 'مفيش سبب رجع.',
  'No delivery detail was returned.': 'مفيش تفاصيل تسليم رجعت.',
  'Close dialog': 'إغلاق النافذة',
  'Harbour Point': 'هاربر بوينت',
  'North Gate Depot': 'مخزن البوابة الشمالية',
  'All alerts acknowledged.': 'تم الإقرار بكل التنبيهات.',
  'Opening dialer...': 'جاري فتح الاتصال...',
  'All quiet on site.': 'كل حاجة هادية في الموقع.',
  'Lift maintenance in progress.': 'صيانة الأسانسير جارية.',
  'Crew leaving the parking deck.': 'الفريق بيسيب جراج العربيات.',
  'Write something first.': 'اكتب حاجة الأول.',
  'Update posted to the shift log.': 'تم نشر التحديث في سجل الوردية.',
  'No resolution notes yet.': 'مفيش ملاحظات حل لسه.',
  'That incident is no longer in the log.': 'الحادثة دي مش في السجل خلاص.',
  'Checked the camera, false alarm.': 'راجعنا الكاميرا، إنذار كاذب.',
  'Security attended and cleared the area.': 'الأمن حضر وأمّن المنطقة.',
  'Maintenance booked with the contractor.': 'الصيانة اتحجزت مع المقاول.',
  'Describe the problem in a few words (6+ characters).':
      'اوصف المشكلة بكام كلمة (6 حروف على الأقل).',
  'That camera no longer exists, or your role cannot create requests.':
      'الكاميرا دي مش موجودة خلاص، أو دورك مش بيقدر يعمل طلبات.',
  'Not yet': 'لسه',
  'No technician notes yet.': 'مفيش ملاحظات فني لسه.',
  'Reseated the cable and verified the stream.':
      'الكابل اتعاد تركيبه واتأكدنا من البث.',
  'Replaced the unit, view realigned.': 'الوحدة اتغيرت والرؤية اتعايرت.',
  'Restarted the encoder, monitored for 20 minutes.':
      'الإنكودر اتعاد تشغيله واتراقب 20 دقيقة.',
  'Add a short note before closing the request.':
      'ضيف ملاحظة قصيرة قبل إغلاق الطلب.',
  'Describe the incident (at least 5 characters).':
      'اوصف الحادثة (5 حروف على الأقل).',
  'Your role cannot raise incidents.': 'دورك مش بيقدر يسجل حوادث.',
  'The display name cannot be empty.': 'اسم العرض مش ينفع يكون فاضي.',
  'Only an Admin can edit a camera record.':
      'الأدمن بس يقدر يعدل سجل الكاميرا.',
  'Invalid value': 'قيمة غير صحيحة',
  'offline': 'غير متصل',
  'No email on file': 'مفيش إيميل مسجل',
  'A backend answered. Detections below come from that model; anything that fails is reported as an error, never invented.':
      'الباك إند رد. الكشوفات تحت جاية من الموديل ده؛ أي فشل بيظهر كخطأ، مش بيتألف.',
  'Load': 'تحميل',
  'Live': 'مباشر',
  'Only an Admin can change emergency contacts.':
      'الأدمن بس يقدر يغيّر جهات اتصال الطوارئ.',
  'Contact added.': 'تمت إضافة جهة الاتصال.',
  'Add emergency contact': 'إضافة جهة اتصال طوارئ',
  'Not found': 'غير موجود',
  'Awaiting response': 'في انتظار الاستجابة',
  'Still active': 'لسه نشطة',
  'No description was recorded for this incident.':
      'مفيش وصف اتسجل للحادثة دي.',
  'Nothing recorded yet.': 'مفيش حاجة مسجلة لسه.',
  'Waiting for an operator to acknowledge.':
      'في انتظار إقرار المشغّل.',
  'Security team is responding on site.': 'فريق الأمن بيستجيب في الموقع.',
  'Handled without a separate in-progress step.':
      'اتتعامل معاها من غير خطوة قيد تنفيذ منفصلة.',
  'Closed by an operator.': 'اتقفلت بواسطة مشغّل.',
  'pending': 'في الانتظار',
  '7 days': '7 أيام',
  '30 days': '30 يوم',
  'All time': 'كل الفترات',
  'Custom': 'مخصص',
  'There is nothing to export with these filters.':
      'مفيش حاجة تتصدّر بالفلاتر دي.',
  'Exporting': 'جاري التصدير',
  'Enter your password.': 'اكتب الباسورد بتاعك.',
  'ID card photo attached': 'صورة البطاقة مرفقة',
  'Marked as read.': 'تم التحديد كمقروء.',
  'Enabled': 'مفعّل',
  'Blocked': 'محجوب',
  'Not enabled': 'غير مفعّل',
  'How to unblock': 'إزاي تفتح الحجب',
  'Open the browser site settings for this origin and allow notifications, then reload the app.':
      'افتح إعدادات الموقع في المتصفح للنطاق ده واسمح بالإشعارات، وبعدين أعد تحميل التطبيق.',
  'Allowed': 'مسموح',
  'Enter the site name.': 'اكتب اسم الموقع.',
  'System settings saved for this session.':
      'إعدادات النظام اتحفظت للجلسة دي.',
  'Opening the event stream...': 'جاري فتح بث الأحداث...',
  'Realtime stream closed.': 'بث الأحداث اتقفل.',
  'You cannot remove your own Admin role.':
      'مش ممكن تشيل دور الأدمن من نفسك.',
  'You cannot disable your own account.': 'مش ممكن تعطّل حسابك بنفسك.',
  'Disable account': 'تعطيل الحساب',
  'An emergency is sounding the alarm.': 'فيه طارئ بيشغّل الإنذار.',
  'Acknowledged. Silence the siren when the team is moving.':
      'تم الإقرار. اسكت الصفارة لما الفريق يتحرك.',
  'A critical or high emergency sounds the alarm and vibrates the phone.':
      'أي طارئ حرج أو عالي بيشغّل الإنذار ويهزّ التليفون.',
  'Alarm sound armed. New critical emergencies will ring.':
      'صوت الإنذار جاهز. أي طارئ حرج جديد هيرن.',
  'Alarm sound turned off.': 'صوت الإنذار اتقفل.',
  'Not checked yet. The app works with demo data until you connect a backend.':
      'لسه ماتفحصش. التطبيق شغال ببيانات تجريبية لحد ما توصل باك إند.',
  'FastAPI': 'FastAPI',
  'unknown': 'غير معروف',
  'Backend is reachable.': 'الباك إند متاح.',
  'NOT CHECKED': 'لم يُفحص',
  'REACHABLE': 'متاح',
  'CAMERA OFFLINE': 'الكاميرا غير متصلة',
  'UNDER MAINTENANCE': 'تحت الصيانة',
  'unknown model': 'موديل غير معروف',
  'Backend is answering.': 'الباك إند بيرد.',
  'Email or password is incorrect.': 'الإيميل أو الباسورد غلط.',
  'Command': 'الأوامر',
  'System': 'النظام',
  'security member': 'فرد أمن',

  // Status, validation and notification copy
  'just now': 'الآن',
  'Not saved to the server yet.': 'لسه ماتحفظش على السيرفر.',
  'Server push status has not been checked.':
      'حالة إشعارات السيرفر لسه ماتفحصتش.',
  'No endpoint configured. Notifications are in-app only.':
      'مفيش endpoint مُعدّ. الإشعارات داخل التطبيق بس.',
  'Account disabled': 'الحساب معطّل',
  'Enable account': 'تفعيل الحساب',
  'Add an SSE endpoint in System settings before connecting.':
      'ضيف endpoint لـ SSE في إعدادات النظام قبل الاتصال.',
  'Disconnected. In-app notifications still work.':
      'الاتصال اتقطع. الإشعارات داخل التطبيق لسه شغالة.',
  'Stream open. New server notifications appear in the center.':
      'البث مفتوح. إشعارات السيرفر الجديدة بتظهر في المركز.',
  'The endpoint did not accept the stream. Check the URL and CORS.':
      'الـ endpoint ماقبلش البث. راجع الرابط وإعدادات CORS.',
  'Server-Sent Events need the web build. In-app notifications still work.':
      'Server-Sent Events محتاجة نسخة الويب. الإشعارات داخل التطبيق لسه شغالة.',
  'No cameras registered': 'مفيش كاميرات مسجلة',
  'Critical incident open': 'حادثة حرجة مفتوحة',
  'Attention needed': 'محتاج انتباه',
  'Degraded - cameras need a look': 'أداء منخفض - الكاميرات محتاجة مراجعة',
  'All systems normal': 'كل الأنظمة طبيعية',
  'Enter a contact name with at least 2 characters.':
      'اكتب اسم جهة الاتصال بحرفين على الأقل.',
  'Use digits, spaces, +, - or brackets only.':
      'استخدم أرقام ومسافات و + و - أو أقواس بس.',
  'That phone number looks too short.': 'رقم التليفون ده قصير أوي.',
  'This build cannot play the alarm. Open the web console to use the siren.':
      'النسخة دي مش بتشغّل الإنذار. افتح نسخة الويب عشان تستخدم الصفارة.',
  'Alarm sound is off. Incidents still appear in-app.':
      'صوت الإنذار مقفول. الحوادث لسه بتظهر في التطبيق.',
  'Enable the alarm sound first.': 'فعّل صوت الإنذار الأول.',
  'The alarm is not sounding.': 'الإنذار مش شغال.',
  'Alarm silenced.': 'تم إسكات الإنذار.',
  'Desktop notifications need the web build.':
      'تنبيهات سطح المكتب محتاجة نسخة الويب.',
  'Desktop notifications are enabled.': 'تنبيهات سطح المكتب مفعّلة.',
  'The browser blocked notifications. Allow them in site settings, then reload.':
      'المتصفح حجب الإشعارات. اسمح بيها في إعدادات الموقع وبعدين أعد التحميل.',
  'Notification permission was not granted.': 'إذن الإشعارات ماتمنحش.',
  'Checking the backend push configuration...':
      'جاري فحص إعدادات إشعارات الباك إند...',
  'not_configured': 'غير مُعدّ',
  'Configured': 'مُعدّ',
  'Saving incidents to the server...':
      'جاري حفظ الحوادث على السيرفر...',
  'Idle': 'خامل',
  'Thumbnails are the newest still from each camera, refreshed as the site uploads them.':
      'الصور المصغرة أحدث لقطة من كل كاميرا، وبتتحدث لما الموقع يرفع صور.',
  'Could not update it.': 'مش قادر أحدثه.',
  'Could not complete the request.': 'مش قادر أخلص الطلب.',
  'This Firebase account is disabled.': 'حساب Firebase ده معطّل.',
  'Too many attempts. Wait a minute and try again.':
      'محاولات كتير. استنى دقيقة وجرب تاني.',
  'Email/password sign-in is not enabled in Firebase Authentication.':
      'تسجيل الدخول بالإيميل والباسورد مش مفعّل في Firebase Authentication.',
  'TERRA_FIREBASE_API_KEY is not a valid Firebase web API key.':
      'TERRA_FIREBASE_API_KEY مش مفتاح Firebase web API صحيح.',
  'Sample': 'عينة',
  'Export': 'تصدير',
  'Contact updated.': 'تم تحديث جهة الاتصال.',
  'Edit contact': 'تعديل جهة الاتصال',
  'Evidence': 'الأدلة',
  'Resolution notes': 'ملاحظات الحل',
  'Not started yet.': 'لسه مابدأش.',
  'Filter incidents by date': 'فلترة الحوادث بالتاريخ',
  'Unsupported': 'غير مدعوم',
  'Enable desktop alerts': 'تفعيل تنبيهات سطح المكتب',
  'Checking': 'جاري الفحص',
  'API offline': 'الـ API مش شغال',
  'Not checked': 'لم يُفحص',
  'Only a new incident can be acknowledged.':
      'الحادثة الجديدة بس ممكن تتأكد.',
  'This incident cannot move to in progress.':
      'الحادثة دي مش ممكن تتنقل لقيد التنفيذ.',
  'operator': 'مشغّل',
  'Start the endpoint with http:// or https://.':
      'ابدأ الـ endpoint بـ http:// أو https://.',
  'Only an Admin can change system settings.':
      'الأدمن بس يقدر يغيّر إعدادات النظام.',
  'Save an SSE endpoint before connecting.':
      'احفظ endpoint لـ SSE قبل الاتصال.',
  'No endpoint configured. In-app notifications only.':
      'مفيش endpoint مُعدّ. إشعارات داخل التطبيق بس.',
  'User management needs an administrator session on the server.':
      'إدارة المستخدمين محتاجة جلسة أدمن على السيرفر.',
  'Enter your full name.': 'اكتب اسمك بالكامل.',
  'That name is too short.': 'الاسم ده قصير أوي.',
  'Enter your email address.': 'اكتب إيميلك.',
  'An email address cannot contain spaces.': 'الإيميل مش فيه مسافات.',
  'Enter a valid email, for example name@site.com.':
      'اكتب إيميل صحيح، مثال name@site.com.',
  'Enter a password.': 'اكتب باسورد.',
  'Use at least 8 characters.': 'استخدم 8 حروف على الأقل.',
  'Include at least one letter and one number.':
      'لازم حرف واحد ورقم واحد على الأقل.',
  'This browser can show a desktop alert for new emergencies.':
      'المتصفح ده يقدر يعرض تنبيه سطح المكتب للطوارئ الجديدة.',
  'Notifications are blocked for this site. Allow them in the browser site settings, then reload.':
      'الإشعارات محجوبة للموقع ده. اسمح بيها في إعدادات المتصفح وبعدين أعد التحميل.',
  'Permission has not been granted yet. Enable it to receive desktop alerts.':
      'الإذن ماتمنحش لسه. فعّله عشان تستلم تنبيهات سطح المكتب.',
  'This browser does not support desktop notifications.':
      'المتصفح ده مش بيدعم إشعارات سطح المكتب.',
  'CSV copied to the clipboard.': 'تم نسخ CSV للحافظة.',
  'Enable the alarm once, then it rings for new emergencies.':
      'فعّل الإنذار مرة، وبعدها هيرن مع الطوارئ الجديدة.',
  'Cameras on site': 'الكاميرات في الموقع',
  'Snapshot demo. Connect your site to go live.':
      'عرض تجريبي للصور. وصّل موقعك عشان تشتغل مباشر.',
  'FRAME IS OLD': 'الصورة قديمة',
  'Demo incident set restored': 'تم استرجاع مجموعة الحوادث التجريبية',
  'open alert': 'تنبيه مفتوح',
  'open alerts': 'تنبيهات مفتوحة',
};

/// Static fragments of strings that are built around a runtime value.
/// Longest first: a short fragment can never cut into a longer match.
const List<List<String>> phraseParts = <List<String>>[
  [' Changes are saved on this device immediately and mirrored to the server when it is reachable.', ' التغييرات بتتحفظ على الجهاز فورًا وبتتزامن مع السيرفر لما يكون متاح.'],
  ['. This is the camera reference frame, not the recorded incident image.', '. دي الصورة المرجعية للكاميرا مش صورة الحادثة المسجلة.'],
  ['. The camera flag is cleared and the request stays in history.', '. علامة الكاميرا بتتشال والطلب بيفضل في السجل.'],
  [' on site. Open Alerts to acknowledge one and take it.', ' في الموقع. افتح التنبيهات عشان تأكد واحدة وتاخدها.'],
  ['. Check power and network before trusting this view.', '. راجع الكهربا والشبكة قبل ما تعتمد على الشاشة دي.'],
  [' did not answer. Start the backend, then try again.', ' ماردّش. شغّل الباك إند وجرب تاني.'],
  ['This platform cannot open a dialer from Flutter. ', 'المنصة دي مش قادرة تفتح الاتصال من Flutter. '],
  [' incidents and their update history are in the ', ' حادثة وسجل تحديثاتها في '],
  [' The device copy is still complete and saved.', ' النسخة على الجهاز لسه كاملة ومحفوظة.'],
  [' acknowledged. You can silence the alarm now.', ' تم الإقرار. تقدر تسكت الإنذار دلوقتي.'],
  [' has been copied - dial it on your phone.', ' اتنسخ - اتصل بيه من تليفونك.'],
  ['This device could not sound the alarm: ', 'الجهاز ده مش قادر يشغّل الإنذار: '],
  ['This browser could not prepare audio: ', 'المتصفح ده مش قادر يجهّز الصوت: '],
  ['The phone could not start the alarm: ', 'التليفون مش قادر يشغّل الإنذار: '],
  ['? The assignment is saved with it.', '؟ الإسناد بيتحفظ معاه.'],
  ['Could not change account access: ', 'مش قادر أغيّر صلاحية الحساب: '],
  ['Could not read the push status: ', 'مش قادر أقرأ حالة الإشعارات: '],
  [' first, then silence the siren.', ' الأول وبعدها اسكت الصفارة.'],
  [' joined the security roster as ', ' انضم لفريق الأمن بدور '],
  [' raised and added to the queue.', ' اتسجلت واتضافت للقائمة.'],
  ['The browser blocked the alarm: ', 'المتصفح حجب الإنذار: '],
  ['Could not load the user list: ', 'مش قادر أحمّل قائمة المستخدمين: '],
  [' detected by the AI backend (', ' تم كشفه بواسطة باك إند الذكاء الاصطناعي ('],
  [' before silencing the alarm.', ' قبل إسكات الإنذار.'],
  ['Could not change the role: ', 'مش قادر أغيّر الدور: '],
  ['Could not issue a pass for ', 'مش قادر أصدر تصريح لـ '],
  [' waiting for confirmation.', ' في انتظار التأكيد.'],
  ['Emergency acknowledged by ', 'تم الإقرار بالطارئ بواسطة '],
  ['That incident is already ', 'الحادثة دي بالفعل '],
  [' was edited by an admin.', ' اتعدلت بواسطة الأدمن.'],
  ['CSV copied and saved to ', 'تم نسخ CSV وحفظه في '],
  [' removed from the team.', ' اتشال من الفريق.'],
  ['Firebase sign-in failed', 'تسجيل الدخول بـ Firebase فشل'],
  ['No signal - last frame ', 'مفيش إشارة - آخر لقطة '],
  ['Opening the dialer for ', 'فتح الاتصال بـ '],
  [' moved to in progress.', ' اتنقلت لقيد التنفيذ.'],
  [' registered device(s).', ' جهاز مسجل.'],
  ['The push test failed: ', 'اختبار الإشعارات فشل: '],
  [' from that detection.', ' من الكشف ده.'],
  [' is already resolved.', ' متحلّة بالفعل.'],
  [' was acknowledged by ', ' تم الإقرار بها بواسطة '],
  ['Response quality for ', 'جودة الاستجابة لـ '],
  [' marked in progress.', ' اتنقلت لقيد التنفيذ.'],
  ['Server sync failed: ', 'فشل حفظ البيانات على السيرفر: '],
  [' confirmed · pass ', ' تم التأكيد · تصريح '],
  ['Backend reported "', 'الباك إند رجّع "'],
  ['Latest still from ', 'أحدث صورة من '],
  [' open maintenance', ' صيانة مفتوحة'],
  [' selected (demo).', ' اتحدد (تجريبي).'],
  ['Estimated across ', 'تقدير على '],
  ['The admin API at ', 'الـ API الإداري على '],
  [' need a response', ' محتاجين استجابة'],
  ['server database.', 'قاعدة بيانات السيرفر.'],
  [' critical alert', ' تنبيه حرج'],
  [' is unassigned.', ' مش مُسندة.'],
  [' maintenance - ', ' صيانة - '],
  [' notifications ', ' الإشعارات '],
  ['Notifications (', 'الإشعارات ('],
  [' ON THIS FLOOR', ' في الطابق ده'],
  [' acknowledged.', ' تم الإقرار بها.'],
  [' critical open', ' حرجة مفتوحة'],
  [' signed in as ', ' سجّل الدخول كـ '],
  ['% acknowledged', '% تم الإقرار'],
  ['Emergencies - ', 'الطوارئ - '],
  ['Who is taking ', 'مين هياخد '],
  [' assigned to ', ' مُسندة إلى '],
  [' confidence).', ' ثقة).'],
  [' created for ', ' اتعملت لـ '],
  [' detected in ', ' تم كشفه في '],
  [' stale camera', ' كاميرا قديمة'],
  [' · requested ', ' · مطلوب '],
  ['Call placed: ', 'تم الاتصال: '],
  ['Connected to ', 'متصل بـ '],
  ['Triggered by ', 'متسبب من '],
  [' - security ', ' - أمن '],
  [' permissions', ' صلاحية'],
  [' was closed.', ' اتقفلت.'],
  ['Accepted by ', 'تم القبول بواسطة '],
  ['Acknowledge ', 'أكّد '],
  ['Assigned to ', 'مُسند إلى '],
  ['Last update ', 'آخر تحديث '],
  ['Maintenance ', 'الصيانة '],
  ['Open issue: ', 'مشكلة مفتوحة: '],
  ['Recorded by ', 'سجّلها '],
  ['Reopened by ', 'أُعيد فتحها بواسطة '],
  ['Update log (', 'سجل التحديثات ('],
  ['• database: ', '• قاعدة البيانات: '],
  [' completed.', ' تم إنهاءها.'],
  [' issued to ', ' اتصدر لـ '],
  [' on duty · ', ' في الخدمة · '],
  [' open alert', ' تنبيه مفتوح'],
  [' refreshed.', ' اتحدثت.'],
  [', captured ', '، تم التقاطها '],
  ['Assigned · ', 'مُسند · '],
  ['Connected: ', 'متصل: '],
  ['Downloaded ', 'تم تنزيل '],
  ['Incidents (', 'الحوادث ('],
  ['Sections - ', 'الأقسام - '],
  [' declined.', ' تم الرفض.'],
  [' emergency', ' طارئ'],
  [' raised a ', ' رفعت '],
  [' reopened.', ' أُعيد فتحها.'],
  [' reporting', ' بتعمل'],
  [' resolved.', ' تم حلها.'],
  [' still new', ' لسه جديد'],
  ['Closed by ', 'اتقفلت بواسطة '],
  ['Completed ', 'تم في '],
  ['Emergency ', 'طارئ '],
  [' in range', ' في الفترة'],
  [' incident', ' حادثة'],
  [' updated.', ' اتحدثت.'],
  [') - pass ', ') - تصريح '],
  ['Incident ', 'الحادثة '],
  ['New pass ', 'تصريح جديد '],
  ['Operator ', 'المشغّل '],
  [' cameras', ' كاميرا'],
  [' cannot ', ' مش قادر '],
  [' flagged', ' اتعلم عليها'],
  [' is now ', ' بقى دلوقتي '],
  [' request', ' طلب'],
  [' waiting', ' في الانتظار'],
  ['% health', '% صحة'],
  ['% uptime', '% تشغيل'],
  ['Lowest: ', 'الأقل: '],
  ['Server: ', 'السيرفر: '],
  ['Status: ', 'الحالة: '],
  [' active', ' نشط'],
  [' alert.', ' تنبيه.'],
  [' floor ', ' الطابق '],
  [' logged', ' مسجلة'],
  [' opened', ' اتفتح'],
  ['Raised ', 'تم رفع '],
  ['Remove ', 'إزالة '],
  ['System ', 'النظام '],
  [' total', ' إجمالي'],
  ['Floor ', 'الطابق '],
  ['Since ', 'من '],
  ['There ', 'فيه '],
  ['score ', 'النتيجة '],
  [' for ', ' لـ '],
  [' open', ' مفتوح'],
  ['Call ', 'اتصال بـ '],
  ['Pass ', 'تصريح '],
  ['Tech ', 'الفني '],
  [' at ', ' في '],
  [' now', ' دلوقتي'],
  [' of ', ' من '],
];
