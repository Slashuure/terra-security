import 'models.dart';

/// ---------------------------------------------------------------------------
/// DEMO DATA
/// ---------------------------------------------------------------------------
/// A small, believable building so the screens have something to show before
/// you wire the UI to a real backend. Everything is generated relative to
/// `DateTime.now()`, so the "captured 42s ago" labels are always sensible.
///
/// The app does NOT talk to a camera server. Every camera, frame and incident
/// below is sample data; the screens say so where it matters.
///
/// To connect a real site later, replace these static builders with your API
/// calls and keep the same model types.
/// ---------------------------------------------------------------------------
class DemoData {
  const DemoData._();

  static const String siteName = 'Riverside Tower';
  static const String siteAddress = '48 Riverside Walk, Docklands';
  static const String siteCode = 'RVT-02';

  /// 14 cameras across the four floors that also exist on the site map:
  /// 12 online (2 with stale frames), 1 in maintenance, 1 offline.
  static List<Camera> cameras() {
    final DateTime now = DateTime.now();

    DateTime ago(int seconds) => now.subtract(Duration(seconds: seconds));

    return <Camera>[
      Camera(
        id: 'CAM-01',
        name: 'Lobby north',
        zone: 'Lobby',
        floor: SiteFloor.ground,
        kind: CameraKind.lobby,
        status: CameraStatus.online,
        lastCapture: ago(18),
      ),
      Camera(
        id: 'CAM-02',
        name: 'Lobby south',
        zone: 'Lobby',
        floor: SiteFloor.ground,
        kind: CameraKind.lobby,
        status: CameraStatus.online,
        lastCapture: ago(44),
      ),
      Camera(
        id: 'CAM-03',
        name: 'Main entrance',
        zone: 'Entrance',
        floor: SiteFloor.ground,
        kind: CameraKind.entrance,
        status: CameraStatus.online,
        lastCapture: ago(9),
      ),
      Camera(
        id: 'CAM-04',
        name: 'East corridor',
        zone: 'Corridor',
        floor: SiteFloor.ground,
        kind: CameraKind.corridor,
        status: CameraStatus.online,
        lastCapture: ago(67),
      ),
      Camera(
        id: 'CAM-05',
        name: 'Elevator bank',
        zone: 'Core',
        floor: SiteFloor.ground,
        kind: CameraKind.elevator,
        status: CameraStatus.online,
        lastCapture: ago(31),
      ),
      Camera(
        id: 'CAM-06',
        name: 'Parking deck A',
        zone: 'Parking',
        floor: SiteFloor.parking,
        kind: CameraKind.parking,
        status: CameraStatus.online,
        lastCapture: ago(196),
        resolution: '1440p',
      ),
      Camera(
        id: 'CAM-07',
        name: 'Parking ramp',
        zone: 'Parking',
        floor: SiteFloor.parking,
        kind: CameraKind.parking,
        status: CameraStatus.online,
        lastCapture: ago(52),
      ),
      Camera(
        id: 'CAM-08',
        name: 'Service yard',
        zone: 'Service',
        floor: SiteFloor.ground,
        kind: CameraKind.service,
        status: CameraStatus.maintenance,
        lastCapture: ago(365),
        resolution: '720p',
        signal: 2,
        flagged: true,
        flagReason: 'Housing loose after cleaning - ticket #4821',
        maintenanceNote: 'Housing refit booked for 06:00',
      ),
      Camera(
        id: 'CAM-09',
        name: 'Gym and leisure',
        zone: 'Leisure',
        floor: SiteFloor.level1,
        kind: CameraKind.leisure,
        status: CameraStatus.online,
        lastCapture: ago(25),
      ),
      Camera(
        id: 'CAM-10',
        name: 'Restaurant terrace',
        zone: 'Dining',
        floor: SiteFloor.level1,
        kind: CameraKind.restaurant,
        status: CameraStatus.online,
        lastCapture: ago(110),
      ),
      Camera(
        id: 'CAM-11',
        name: 'Meeting room 2',
        zone: 'Meetings',
        floor: SiteFloor.level1,
        kind: CameraKind.meeting,
        status: CameraStatus.online,
        lastCapture: ago(41),
      ),
      Camera(
        id: 'CAM-12',
        name: 'Suite lift lobby',
        zone: 'Suites',
        floor: SiteFloor.level1,
        kind: CameraKind.suite,
        status: CameraStatus.online,
        lastCapture: ago(148),
      ),
      Camera(
        id: 'CAM-13',
        name: 'Rooftop terrace',
        zone: 'Rooftop',
        floor: SiteFloor.rooftop,
        kind: CameraKind.rooftop,
        status: CameraStatus.online,
        lastCapture: ago(14),
      ),
      Camera(
        id: 'CAM-14',
        name: 'Plant room',
        zone: 'Plant',
        floor: SiteFloor.rooftop,
        kind: CameraKind.plant,
        status: CameraStatus.offline,
        lastCapture: ago(742),
        resolution: '720p',
        signal: 1,
        flagged: true,
        flagReason: 'No heartbeat since 02:10',
        maintenanceNote: 'Power supply under test',
      ),
    ];
  }

  /// Incidents across the last ~11 hours. Some are still open, some were
  /// acknowledged, most are resolved - that mix is what the dashboard charts
  /// and the incident history are built from.
  static List<AlertEvent> alerts() {
    final DateTime now = DateTime.now();

    DateTime ago({int minutes = 0, int hours = 0}) =>
        now.subtract(Duration(minutes: minutes + hours * 60));

    return <AlertEvent>[
      AlertEvent(
        id: 'INC-1052',
        cameraId: 'CAM-14',
        cameraName: 'Plant room',
        zone: 'Plant room',
        floor: SiteFloor.rooftop,
        kind: AlertKind.fire,
        message: 'Smoke signature detected near the boiler intake.',
        time: ago(minutes: 3),
        severity: AlertSeverity.critical,
      ),
      AlertEvent(
        id: 'INC-1051',
        cameraId: 'CAM-07',
        cameraName: 'Parking ramp',
        zone: 'Vehicle ramp',
        floor: SiteFloor.parking,
        kind: AlertKind.intrusion,
        message: 'Person on foot inside the vehicle ramp after hours.',
        time: ago(minutes: 22),
        severity: AlertSeverity.high,
      ),
      AlertEvent(
        id: 'INC-1050',
        cameraId: 'CAM-04',
        cameraName: 'East corridor',
        zone: 'East corridor',
        floor: SiteFloor.ground,
        kind: AlertKind.motion,
        message: 'Movement in a corridor that is normally empty at night.',
        time: ago(minutes: 41),
        severity: AlertSeverity.low,
      ),
      AlertEvent(
        id: 'INC-1049',
        cameraId: 'CAM-08',
        cameraName: 'Service yard',
        zone: 'Service yard',
        floor: SiteFloor.ground,
        kind: AlertKind.tamper,
        message: 'Camera housing nudged, view angle shifted by 6 degrees.',
        time: ago(hours: 1, minutes: 5),
        severity: AlertSeverity.medium,
        status: IncidentStatus.acknowledged,
        assignedTo: 'RS',
      ),
      AlertEvent(
        id: 'INC-1048',
        cameraId: 'CAM-11',
        cameraName: 'Meeting room 2',
        zone: 'Meeting room 2',
        floor: SiteFloor.level1,
        kind: AlertKind.medical,
        message: 'Person motionless on the floor beside the meeting table.',
        time: ago(hours: 1, minutes: 40),
        severity: AlertSeverity.critical,
        status: IncidentStatus.acknowledged,
        assignedTo: 'ZK',
      ),
      AlertEvent(
        id: 'INC-1047',
        cameraId: 'CAM-06',
        cameraName: 'Parking deck A',
        zone: 'Deck A',
        floor: SiteFloor.parking,
        kind: AlertKind.intrusion,
        message: 'Two people circling parked vehicles, one testing door handles.',
        time: ago(hours: 2, minutes: 10),
        severity: AlertSeverity.high,
        status: IncidentStatus.resolved,
        assignedTo: 'AM',
        resolutionNotes: 'Security walked the deck. Couple waiting for a lift, no damage found.',
      ),
      AlertEvent(
        id: 'INC-1046',
        cameraId: 'CAM-01',
        cameraName: 'Lobby north',
        zone: 'Lobby',
        floor: SiteFloor.ground,
        kind: AlertKind.motion,
        message: 'Motion after hours near the reception desk.',
        time: ago(hours: 3, minutes: 5),
        severity: AlertSeverity.low,
        status: IncidentStatus.resolved,
        assignedTo: 'AM',
        resolutionNotes: 'Cleaning crew arriving early. Verified against the rota.',
      ),
      AlertEvent(
        id: 'INC-1045',
        cameraId: 'CAM-10',
        cameraName: 'Restaurant terrace',
        zone: 'Terrace',
        floor: SiteFloor.level1,
        kind: AlertKind.tamper,
        message: 'Camera view obscured for 40 seconds.',
        time: ago(hours: 3, minutes: 50),
        severity: AlertSeverity.medium,
        status: IncidentStatus.resolved,
        assignedTo: 'RS',
        resolutionNotes: 'Terrace umbrella moved in the wind. View restored.',
      ),
      AlertEvent(
        id: 'INC-1044',
        cameraId: 'CAM-03',
        cameraName: 'Main entrance',
        zone: 'Entrance',
        floor: SiteFloor.ground,
        kind: AlertKind.intrusion,
        message: 'Door held open beyond the 30 second threshold.',
        time: ago(hours: 4, minutes: 30),
        severity: AlertSeverity.high,
        status: IncidentStatus.resolved,
        assignedTo: 'ZK',
        resolutionNotes: 'Delivery driver propping the door. Rebriefed on access rules.',
      ),
      AlertEvent(
        id: 'INC-1043',
        cameraId: 'CAM-05',
        cameraName: 'Elevator bank',
        zone: 'Core',
        floor: SiteFloor.ground,
        kind: AlertKind.motion,
        message: 'Repeated lift calls from an empty lobby.',
        time: ago(hours: 5, minutes: 15),
        severity: AlertSeverity.low,
        status: IncidentStatus.resolved,
        assignedTo: 'JT',
        resolutionNotes: 'Sticky call button on car 2. Logged with the lift contractor.',
      ),
      AlertEvent(
        id: 'INC-1042',
        cameraId: 'CAM-13',
        cameraName: 'Rooftop terrace',
        zone: 'Terrace',
        floor: SiteFloor.rooftop,
        kind: AlertKind.tamper,
        message: 'Rooftop camera shifted during high wind.',
        time: ago(hours: 6, minutes: 40),
        severity: AlertSeverity.medium,
        status: IncidentStatus.resolved,
        assignedTo: 'JT',
        resolutionNotes: 'Bracket retorqued, view realigned and verified.',
      ),
      AlertEvent(
        id: 'INC-1041',
        cameraId: 'CAM-09',
        cameraName: 'Gym and leisure',
        zone: 'Gym',
        floor: SiteFloor.level1,
        kind: AlertKind.motion,
        message: 'Pool edge motion outside opening hours.',
        time: ago(hours: 8, minutes: 20),
        severity: AlertSeverity.low,
        status: IncidentStatus.resolved,
        assignedTo: 'RS',
        resolutionNotes: 'Pool cleaner on site. Contractor badge checked.',
      ),
      AlertEvent(
        id: 'INC-1040',
        cameraId: 'CAM-02',
        cameraName: 'Lobby south',
        zone: 'Lobby',
        floor: SiteFloor.ground,
        kind: AlertKind.intrusion,
        message: 'Tailgating through the south turnstile.',
        time: ago(hours: 9, minutes: 30),
        severity: AlertSeverity.high,
        status: IncidentStatus.resolved,
        assignedTo: 'ZK',
        resolutionNotes: 'Staff member badged in a visitor. Coaching note issued.',
      ),
      AlertEvent(
        id: 'INC-1039',
        cameraId: 'CAM-12',
        cameraName: 'Suite lift lobby',
        zone: 'Suite corridor',
        floor: SiteFloor.level1,
        kind: AlertKind.motion,
        message: 'Movement in the suite corridor after midnight.',
        time: ago(hours: 10, minutes: 45),
        severity: AlertSeverity.low,
        status: IncidentStatus.resolved,
        assignedTo: 'AM',
        resolutionNotes: 'Guest returning late. Identity confirmed at the desk.',
      ),
    ];
  }

  /// The feed shown at the bottom of the dashboard.
  static List<ActivityEntry> activity() {
    final DateTime now = DateTime.now();

    DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

    return <ActivityEntry>[
      ActivityEntry(
        kind: ActivityKind.emergency,
        title: 'Fire alert raised',
        detail: 'CAM-14 Plant room - smoke signature',
        time: ago(3),
      ),
      ActivityEntry(
        kind: ActivityKind.inspection,
        title: 'Round 04 completed',
        detail: 'Night shift - 14 cameras checked',
        time: ago(7),
      ),
      ActivityEntry(
        kind: ActivityKind.motion,
        title: 'Motion cleared',
        detail: 'CAM-04 East corridor - staff member',
        time: ago(13),
      ),
      ActivityEntry(
        kind: ActivityKind.update,
        title: 'Update posted',
        detail: 'Lift maintenance until 06:00',
        time: ago(26),
      ),
      ActivityEntry(
        kind: ActivityKind.issue,
        title: 'Service yard flagged',
        detail: 'Camera housing loose - ticket #4821',
        time: ago(38),
      ),
      ActivityEntry(
        kind: ActivityKind.system,
        title: 'Snapshot sync',
        detail: '14 camera stills refreshed',
        time: ago(54),
      ),
    ];
  }

  /// The named parts of the building, used by the camera filters and the list
  /// on the site map screen.
  static List<SiteSection> sections() {
    return  <SiteSection>[
      SiteSection(
        id: 'sec-lobby',
        name: 'Lobby and entrance',
        floor: SiteFloor.ground,
        cameraIds: <String>['CAM-01', 'CAM-02', 'CAM-03'],
        summary: 'Reception, turnstiles, main doors',
      ),
      SiteSection(
        id: 'sec-core',
        name: 'Core and corridors',
        floor: SiteFloor.ground,
        cameraIds: <String>['CAM-04', 'CAM-05', 'CAM-08'],
        summary: 'Elevator bank, east corridor, service',
      ),
      SiteSection(
        id: 'sec-parking',
        name: 'Parking',
        floor: SiteFloor.parking,
        cameraIds: <String>['CAM-06', 'CAM-07'],
        summary: 'Level 1 deck and vehicle ramp',
      ),
      SiteSection(
        id: 'sec-dining',
        name: 'Leisure and dining',
        floor: SiteFloor.level1,
        cameraIds: <String>['CAM-09', 'CAM-10'],
        summary: 'Gym, pool edge, restaurant terrace',
      ),
      SiteSection(
        id: 'sec-suites',
        name: 'Meetings and suites',
        floor: SiteFloor.level1,
        cameraIds: <String>['CAM-11', 'CAM-12'],
        summary: 'Meeting rooms and suite lift lobby',
      ),
      SiteSection(
        id: 'sec-roof',
        name: 'Rooftop and plant',
        floor: SiteFloor.rooftop,
        cameraIds: <String>['CAM-13', 'CAM-14'],
        summary: 'Terrace, plant room, boiler intake',
      ),
    ];
  }

  /// Schematic plans for the four floors. Coordinates are 0..1 of the drawing
  /// area. These are illustrative layouts, not architectural drawings.
  static List<FloorPlan> floorPlans() {
    return  <FloorPlan>[
      FloorPlan(
        name: 'Ground Floor',
        floor: SiteFloor.ground,
        rooms: <BlueprintRoom>[
          BlueprintRoom(label: 'Entrance', x: 0.05, y: 0.06, w: 0.36, h: 0.20),
          BlueprintRoom(label: 'Lobby', x: 0.05, y: 0.30, w: 0.36, h: 0.32),
          BlueprintRoom(label: 'Reception', x: 0.05, y: 0.66, w: 0.36, h: 0.24),
          BlueprintRoom(label: 'East corridor', x: 0.45, y: 0.06, w: 0.20, h: 0.22),
          BlueprintRoom(label: 'Elevators', x: 0.69, y: 0.06, w: 0.24, h: 0.22),
          BlueprintRoom(label: 'Service yard', x: 0.45, y: 0.32, w: 0.48, h: 0.24),
          BlueprintRoom(label: 'Stairs', x: 0.45, y: 0.60, w: 0.22, h: 0.30),
          BlueprintRoom(label: 'Retail unit', x: 0.71, y: 0.60, w: 0.22, h: 0.30),
        ],
        markers: <MapMarker>[
          MapMarker(cameraId: 'CAM-03', x: 0.23, y: 0.16),
          MapMarker(cameraId: 'CAM-01', x: 0.23, y: 0.40),
          MapMarker(cameraId: 'CAM-02', x: 0.23, y: 0.78),
          MapMarker(cameraId: 'CAM-04', x: 0.55, y: 0.17),
          MapMarker(cameraId: 'CAM-05', x: 0.81, y: 0.17),
          MapMarker(cameraId: 'CAM-08', x: 0.69, y: 0.44),
        ],
      ),
      FloorPlan(
        name: 'Level 1',
        floor: SiteFloor.level1,
        rooms: <BlueprintRoom>[
          BlueprintRoom(label: 'Gym', x: 0.05, y: 0.06, w: 0.34, h: 0.36),
          BlueprintRoom(label: 'Pool edge', x: 0.05, y: 0.46, w: 0.34, h: 0.44),
          BlueprintRoom(label: 'Terrace', x: 0.43, y: 0.06, w: 0.50, h: 0.32),
          BlueprintRoom(label: 'Meeting rooms', x: 0.43, y: 0.42, w: 0.28, h: 0.48),
          BlueprintRoom(label: 'Suite lobby', x: 0.75, y: 0.42, w: 0.20, h: 0.48),
        ],
        markers: <MapMarker>[
          MapMarker(cameraId: 'CAM-09', x: 0.22, y: 0.24),
          MapMarker(cameraId: 'CAM-10', x: 0.68, y: 0.22),
          MapMarker(cameraId: 'CAM-11', x: 0.57, y: 0.60),
          MapMarker(cameraId: 'CAM-12', x: 0.85, y: 0.60),
        ],
      ),
      FloorPlan(
        name: 'Parking',
        floor: SiteFloor.parking,
        rooms: <BlueprintRoom>[
          BlueprintRoom(label: 'Deck A', x: 0.05, y: 0.08, w: 0.38, h: 0.40),
          BlueprintRoom(label: 'Deck B', x: 0.05, y: 0.54, w: 0.38, h: 0.36),
          BlueprintRoom(label: 'Ramp', x: 0.47, y: 0.08, w: 0.24, h: 0.40),
          BlueprintRoom(label: 'Stair core', x: 0.47, y: 0.54, w: 0.24, h: 0.36),
          BlueprintRoom(label: 'Plant', x: 0.75, y: 0.08, w: 0.20, h: 0.82),
        ],
        markers: <MapMarker>[
          MapMarker(cameraId: 'CAM-06', x: 0.24, y: 0.28),
          MapMarker(cameraId: 'CAM-07', x: 0.59, y: 0.28),
        ],
      ),
      FloorPlan(
        name: 'Rooftop',
        floor: SiteFloor.rooftop,
        rooms: <BlueprintRoom>[
          BlueprintRoom(label: 'Terrace', x: 0.05, y: 0.06, w: 0.48, h: 0.42),
          BlueprintRoom(label: 'Plant room', x: 0.57, y: 0.06, w: 0.38, h: 0.42),
          BlueprintRoom(label: 'Lift head', x: 0.05, y: 0.54, w: 0.26, h: 0.36),
          BlueprintRoom(label: 'Vent bank', x: 0.35, y: 0.54, w: 0.26, h: 0.36),
          BlueprintRoom(label: 'Tank room', x: 0.65, y: 0.54, w: 0.30, h: 0.36),
        ],
        markers: <MapMarker>[
          MapMarker(cameraId: 'CAM-13', x: 0.29, y: 0.27),
          MapMarker(cameraId: 'CAM-14', x: 0.76, y: 0.27),
        ],
      ),
    ];
  }

  /// Operators that incidents can be assigned to.
  static List<Operator> operators() {
    return  <Operator>[
      Operator(initials: 'ZK', name: 'Zara Khan', role: 'Night supervisor'),
      Operator(initials: 'AM', name: 'Alex Mensah', role: 'Control room'),
      Operator(initials: 'RS', name: 'Rui Silva', role: 'Control room'),
      Operator(initials: 'JT', name: 'Jo Tan', role: 'Site engineer'),
    ];
  }

  /// The incidents above, with a closed-at stamp on the resolved ones so the
  /// analytics screen can calculate a real mean time to resolve.
  static List<AlertEvent> alertsWithResolutionTimes() {
    final List<AlertEvent> list = alerts();
    final List<AlertEvent> result = <AlertEvent>[];
    for (int i = 0; i < list.length; i++) {
      final AlertEvent incident = list[i];
      if (incident.isResolved && incident.resolvedAt == null) {
        final DateTime acknowledgedAt =
            incident.time.add(Duration(minutes: 2 + (i % 4)));
        final DateTime resolvedAt =
            incident.time.add(Duration(minutes: 28 + i * 6));
        result.add(
          incident.copyWith(
            resolvedAt: resolvedAt,
            acknowledgedAt: acknowledgedAt,
            history: <IncidentUpdate>[
              IncidentUpdate(
                time: incident.time,
                action: 'Detected',
                detail: incident.message,
                actor: 'Control room',
                status: IncidentStatus.open,
              ),
              IncidentUpdate(
                time: acknowledgedAt,
                action: 'Acknowledged',
                detail: 'Seen by the control room.',
                actor: 'Control room',
                status: IncidentStatus.acknowledged,
              ),
              IncidentUpdate(
                time: resolvedAt,
                action: 'Resolved',
                detail: incident.resolutionNotes.isEmpty
                    ? 'Closed by an operator.'
                    : incident.resolutionNotes,
                actor: 'Control room',
                status: IncidentStatus.resolved,
              ),
            ],
          ),
        );
      } else if (incident.acknowledged && incident.acknowledgedAt == null) {
        // Acknowledged but still open: give it a real first-response stamp so
        // the dashboard can average response times instead of guessing.
        final DateTime acknowledgedAt =
            incident.time.add(Duration(minutes: 3 + (i % 3)));
        result.add(
          incident.copyWith(
            acknowledgedAt: acknowledgedAt,
            history: <IncidentUpdate>[
              IncidentUpdate(
                time: incident.time,
                action: 'Detected',
                detail: incident.message,
                actor: 'Control room',
                status: IncidentStatus.open,
              ),
              IncidentUpdate(
                time: acknowledgedAt,
                action: 'Acknowledged',
                detail: 'Seen by the control room.',
                actor: 'Control room',
                status: IncidentStatus.acknowledged,
              ),
            ],
          ),
        );
      } else {
        result.add(incident);
      }
    }
    return result;
  }

  /// In-app notification history. A few are unread so the badge has something
  /// honest to count. Nothing here was pushed to a phone.
  static List<AppNotification> notifications() {
    final DateTime now = DateTime.now();

    DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

    return <AppNotification>[
      AppNotification(
        id: 'NTF-2081',
        title: 'Critical: smoke signature',
        body: 'CAM-14 Plant room reported a possible fire signature.',
        time: ago(3),
        severity: AlertSeverity.critical,
        kind: NotificationKind.incident,
        incidentId: 'INC-1052',
        cameraId: 'CAM-14',
      ),
      AppNotification(
        id: 'NTF-2080',
        title: 'Intrusion after hours',
        body: 'CAM-07 Parking ramp detected a person on foot.',
        time: ago(22),
        severity: AlertSeverity.high,
        kind: NotificationKind.incident,
        incidentId: 'INC-1051',
        cameraId: 'CAM-07',
      ),
      AppNotification(
        id: 'NTF-2079',
        title: 'Maintenance request opened',
        body: 'CAM-14 reported a connection failure. Assigned to JT.',
        time: ago(58),
        severity: AlertSeverity.medium,
        kind: NotificationKind.maintenance,
        cameraId: 'CAM-14',
      ),
      AppNotification(
        id: 'NTF-2078',
        title: 'Camera housing loose',
        body: 'CAM-08 Service yard was flagged for a housing refit.',
        time: ago(96),
        severity: AlertSeverity.medium,
        kind: NotificationKind.maintenance,
        cameraId: 'CAM-08',
        read: true,
      ),
      AppNotification(
        id: 'NTF-2077',
        title: 'Incident resolved',
        body: 'INC-1047 Parking deck A closed by AM.',
        time: ago(140),
        severity: AlertSeverity.low,
        kind: NotificationKind.incident,
        incidentId: 'INC-1047',
        read: true,
      ),
      AppNotification(
        id: 'NTF-2076',
        title: 'Shift note posted',
        body: 'Lift maintenance until 06:00. Use the east stairs.',
        time: ago(186),
        severity: AlertSeverity.low,
        kind: NotificationKind.system,
        read: true,
      ),
      AppNotification(
        id: 'NTF-2075',
        title: 'Role changed',
        body: 'Jo Tan was moved to the Viewer role by an admin.',
        time: ago(240),
        severity: AlertSeverity.low,
        kind: NotificationKind.access,
        read: true,
      ),
      AppNotification(
        id: 'NTF-2074',
        title: 'Snapshot sync completed',
        body: '12 of 14 cameras uploaded a still in the last minute.',
        time: ago(320),
        severity: AlertSeverity.low,
        kind: NotificationKind.system,
        read: true,
      ),
    ];
  }

  /// Maintenance requests, newest first. Two are still open.
  static List<MaintenanceRequest> maintenance() {
    final DateTime now = DateTime.now();

    DateTime ago({int minutes = 0, int hours = 0, int days = 0}) => now
        .subtract(Duration(minutes: minutes + hours * 60 + days * 24 * 60));

    return <MaintenanceRequest>[
      MaintenanceRequest(
        id: 'MNT-2011',
        cameraId: 'CAM-14',
        cameraName: 'Plant room',
        floor: SiteFloor.rooftop,
        type: MaintenanceType.connectionFailure,
        description: 'No heartbeat since 02:10. Power supply under test.',
        reportedBy: 'ZK',
        createdAt: ago(hours: 1),
        status: MaintenanceStatus.inProgress,
        technician: 'JT',
        technicianNotes: 'Pulled the PSU. Replacement ordered, ETA 14:00.',
        updatedAt: ago(minutes: 18),
      ),
      MaintenanceRequest(
        id: 'MNT-2010',
        cameraId: 'CAM-08',
        cameraName: 'Service yard',
        floor: SiteFloor.ground,
        type: MaintenanceType.damagedCamera,
        description: 'Housing loose after cleaning. View angle shifted.',
        reportedBy: 'RS',
        createdAt: ago(hours: 3),
        status: MaintenanceStatus.pending,
        technician: 'JT',
      ),
      MaintenanceRequest(
        id: 'MNT-2009',
        cameraId: 'CAM-10',
        cameraName: 'Restaurant terrace',
        floor: SiteFloor.level1,
        type: MaintenanceType.frozenFrame,
        description: 'Frame stuck on the same still for six minutes.',
        reportedBy: 'AM',
        createdAt: ago(days: 1, hours: 2),
        status: MaintenanceStatus.completed,
        technician: 'JT',
        technicianNotes: 'Encoder restarted, stream verified for 20 minutes.',
        updatedAt: ago(days: 1, hours: 1),
        completedAt: ago(days: 1, hours: 1),
      ),
      MaintenanceRequest(
        id: 'MNT-2008',
        cameraId: 'CAM-13',
        cameraName: 'Rooftop terrace',
        floor: SiteFloor.rooftop,
        type: MaintenanceType.cameraProblem,
        description: 'Bracket moved in high wind, horizon tilted.',
        reportedBy: 'JT',
        createdAt: ago(days: 2, hours: 4),
        status: MaintenanceStatus.completed,
        technician: 'JT',
        technicianNotes: 'Bracket retorqued, view realigned and signed off.',
        updatedAt: ago(days: 2, hours: 3),
        completedAt: ago(days: 2, hours: 3),
      ),
      MaintenanceRequest(
        id: 'MNT-2007',
        cameraId: 'CAM-06',
        cameraName: 'Parking deck A',
        floor: SiteFloor.parking,
        type: MaintenanceType.frozenFrame,
        description: 'Stills arriving 3 minutes apart during peak hours.',
        reportedBy: 'AM',
        createdAt: ago(days: 4),
        status: MaintenanceStatus.completed,
        technician: 'RS',
        technicianNotes: 'Switch port flapping. Moved to port 18 and tested.',
        updatedAt: ago(days: 4),
        completedAt: ago(days: 4),
      ),
      MaintenanceRequest(
        id: 'MNT-2006',
        cameraId: 'CAM-04',
        cameraName: 'East corridor',
        floor: SiteFloor.ground,
        type: MaintenanceType.connectionFailure,
        description: 'Dropped offline twice during the night shift.',
        reportedBy: 'ZK',
        createdAt: ago(days: 6),
        status: MaintenanceStatus.completed,
        technician: 'JT',
        technicianNotes: 'Cable crimp replaced at the ceiling box.',
        updatedAt: ago(days: 6),
        completedAt: ago(days: 6),
      ),
    ];
  }

  static SystemSettings settings() {
    return const SystemSettings(
      siteName: siteName,
      emergencyNumber: '911',
      securityTeamNumber: '555-0100',
    );
  }

  /// Emergency numbers. Change these to the numbers used in your country -
  /// this is the only place that needs editing.
  static List<EmergencyContact> contacts() {
    return  <EmergencyContact>[
      EmergencyContact(
        id: 'CT-police',
        name: 'Police',
        type: EmergencyType.police,
        number: '122',
        note: 'Crime, intrusion or immediate threat',
      ),
      EmergencyContact(
        id: 'CT-ambulance',
        name: 'Ambulance',
        type: EmergencyType.ambulance,
        number: '123',
        note: 'Injury, collapse or medical emergency',
      ),
      EmergencyContact(
        id: 'CT-fire',
        name: 'Civil Protection / Fire',
        type: EmergencyType.fire,
        number: '180',
        note: 'Fire, smoke, rescue and civil protection',
      ),
      EmergencyContact(
        id: 'CT-gas',
        name: 'Gas Emergency',
        type: EmergencyType.gas,
        number: '129',
        note: 'Gas leak, smell of gas or damaged line',
      ),
      EmergencyContact(
        id: 'CT-security',
        name: 'Site security team',
        type: EmergencyType.security,
        number: '555-0100',
        note: 'Site security team - non-emergency assistance',
      ),
    ];
  }
}
