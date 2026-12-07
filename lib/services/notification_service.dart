import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'notification_nav_helper.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;


  static const _channelAbsensi = AndroidNotificationDetails(
    'absensi_channel',
    'Pengingat Absensi',
    channelDescription: 'Pengingat jam masuk & pulang kerja',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
  );

  static const _channelGaji = AndroidNotificationDetails(
    'gaji_channel',
    'Gaji & Payroll',
    channelDescription:
        'Notifikasi slip gaji, insentif, dan tunjangan pendidikan',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
  );

  static const _channelThr = AndroidNotificationDetails(
    'thr_channel',
    'THR & Gaji 13',
    channelDescription: 'Notifikasi THR dan gaji ke-13',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
  );

  static const _channelPengaduan = AndroidNotificationDetails(
    'simpeg_urgent_channel',
    'Notifikasi Penting SIMPEG',
    channelDescription: 'Update status pengaduan pegawai',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
    fullScreenIntent: true,
  );

  static const _channelKepegawaian = AndroidNotificationDetails(
    'kepegawaian_channel',
    'Kepegawaian',
    channelDescription:
        'Notifikasi cuti, lembur, dokumen, dan info kepegawaian',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
  );

  static const _channelPengumuman = AndroidNotificationDetails(
    'simpeg_urgent_channel',
    'Notifikasi Penting SIMPEG',
    channelDescription: 'Info & pengumuman dari PDAM',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
    fullScreenIntent: true,
  );

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    Future<void> initWithIcon(String iconName) {
      final settings = InitializationSettings(
        android: AndroidInitializationSettings(iconName),
        iOS: iosInit,
      );
      return _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          NotificationNavHelper.handlePayloadString(response.payload);
        },
      );
    }

    try {
      await initWithIcon('ic_notification');
    } catch (_) {
      try {
        await initWithIcon('ic_stat_onesignal_default');
      } catch (_) {
        await initWithIcon('@mipmap/ic_launcher');
      }
    }

    // Daftarkan semua Notification Channel Android 8+ dengan Importance.max
    // agar notifikasi muncul sebagai pop-up banner & bersuara di semua tipe Android.
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      const channels = [
        AndroidNotificationChannel(
          'simpeg_urgent_channel',
          'Notifikasi Penting SIMPEG',
          description:
              'Notifikasi pop-up banner di layar dan bersuara untuk pengaduan & pengumuman SIMPEG',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          showBadge: true,
        ),
        AndroidNotificationChannel(
          'absensi_channel',
          'Pengingat Absensi',
          description: 'Pengingat jam masuk, pulang, dan rekap absensi',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          showBadge: true,
        ),
        AndroidNotificationChannel(
          'gaji_channel',
          'Gaji & Payroll',
          description:
              'Notifikasi slip gaji, insentif, dan tunjangan pendidikan',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          showBadge: true,
        ),
        AndroidNotificationChannel(
          'thr_channel',
          'THR & Gaji 13',
          description: 'Notifikasi THR dan gaji ke-13',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          showBadge: true,
        ),
        AndroidNotificationChannel(
          'kepegawaian_channel',
          'Kepegawaian',
          description:
              'Notifikasi cuti, lembur, dokumen, sanksi, dan info kepegawaian',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          showBadge: true,
        ),
      ];
      for (final ch in channels) {
        await androidImpl.createNotificationChannel(ch);
      }
    }

    _initialized = true;
  }

  Future<bool> requestPermission() async {
    bool granted = true;

    final AndroidFlutterLocalNotificationsPlugin? androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      final result = await androidImpl.requestNotificationsPermission();
      granted = result ?? true;
    }

    final IOSFlutterLocalNotificationsPlugin? iosImpl = _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    if (iosImpl != null) {
      final result = await iosImpl.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      granted = result ?? true;
    }

    if (androidImpl == null && iosImpl == null) {
      final status = await Permission.notification.request();
      granted = status.isGranted;
    }

    return granted;
  }

  Future<void> enableAbsensiReminder() async {
    final granted = await requestPermission();
    if (!granted) return;

    await _scheduleDaily(
      id: 1,
      hour: 7,
      minute: 30,
      title: 'Waktunya Absen Masuk',
      body: 'Jangan lupa lakukan absensi masuk hari ini.',
      details: _channelAbsensi,
      payload: '{"type":"absensi"}',
    );
    await _scheduleDaily(
      id: 2,
      hour: 16,
      minute: 30,
      title: 'Waktunya Absen Pulang',
      body: 'Jangan lupa lakukan absensi pulang sebelum meninggalkan kantor.',
      details: _channelAbsensi,
      payload: '{"type":"absensi"}',
    );

    await _plugin.show(
      99,
      'Pengingat Absensi Diaktifkan',
      'Kamu akan diingatkan absen masuk (07:30) & pulang (16:30) setiap hari kerja.',
      const NotificationDetails(android: _channelAbsensi),
      payload: '{"type":"absensi"}',
    );
  }

  Future<void> disableAbsensiReminder() async {
    await _plugin.cancel(1);
    await _plugin.cancel(2);
  }

  Future<void> enablePengumumanNotif() async {
    final granted = await requestPermission();
    if (!granted) return;

    await _plugin.show(
      3,
      'Pengumuman Kantor Diaktifkan',
      'Kamu akan menerima notifikasi setiap ada info/pengumuman baru dari PDAM.',
      const NotificationDetails(android: _channelPengumuman),
      payload: '{"type":"pengumuman"}',
    );
  }

  Future<void> disablePengumumanNotif() async {
    await _plugin.cancel(3);
  }

  Future<void> showPengumuman({
    required String title,
    required String body,
    int? pengumumanId,
  }) {
    final id = pengumumanId ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: _channelPengumuman),
      payload: pengumumanId != null
          ? '{"type":"pengumuman","pengumuman_id":$pengumumanId}'
          : '{"type":"pengumuman"}',
    );
  }

  /// Notifikasi: Gaji masuk / Slip diterbitkan
  Future<void> showGajiMasuk({required String title, required String body}) {
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: _channelGaji),
      payload: '{"type":"gaji"}',
    );
  }

  /// Notifikasi: THR masuk
  Future<void> showThrMasuk({required String title, required String body}) {
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: _channelThr),
      payload: '{"type":"thr"}',
    );
  }

  /// Notifikasi: Update status pengaduan
  Future<void> showPengaduan({
    required String title,
    required String body,
    int? pengaduanId,
  }) {
    final id = pengaduanId ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: _channelPengaduan),
      payload: pengaduanId != null
          ? '{"type":"pengaduan","pengaduan_id":$pengaduanId}'
          : '{"type":"pengaduan"}',
    );
  }

  /// Notifikasi: Kepegawaian (cuti, lembur, dokumen)
  Future<void> showKepegawaian({
    required String title,
    required String body,
    String type = 'kepegawaian',
  }) {
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: _channelKepegawaian),
      payload: '{"type":"$type"}',
    );
  }

  Future<void> schedulePengumuman({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    final localDt =
        scheduledDate.isUtc ? scheduledDate.toLocal() : scheduledDate;
    final tzDate = tz.TZDateTime(
      tz.local,
      localDt.year,
      localDt.month,
      localDt.day,
      localDt.hour,
      localDt.minute,
      localDt.second,
    );
    final nowTz = tz.TZDateTime.now(tz.local);
    if (tzDate.isBefore(nowTz)) {
      return;
    }

    final payloadStr = '{"type":"pengumuman","pengumuman_id":$id}';

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        const NotificationDetails(android: _channelPengumuman),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payloadStr,
      );
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzDate,
          const NotificationDetails(android: _channelPengumuman),
          androidScheduleMode: AndroidScheduleMode.inexact,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: payloadStr,
        );
      } catch (_) {}
    }
  }

  Future<void> cancelPengumuman(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  Future<void> _scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required AndroidNotificationDetails details,
    String? payload,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final details0 = NotificationDetails(android: details);

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      details0,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }
}