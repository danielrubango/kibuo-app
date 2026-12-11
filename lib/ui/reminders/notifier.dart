import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/backup/auto_backup_task.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// A notification to show at [at] (PRODUCT: Rappels); [payload] says where
/// touching it leads.
class Notice {
  const Notice({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
  final String payload;
}

/// The guide's test notification: its own number, apart from the reminders
/// (1000 to 4999) and the automatic backup's (7001).
const testNoticeId = 8001;

/// The reminders' channel, named in kibuo's language in Android's settings
/// (owner, 12 December 2026); the guide's test notification shares it.
AndroidNotificationChannel reminderChannel(AppLocalizations l) =>
    AndroidNotificationChannel(
      'reminders',
      l.remindersChannel,
      description: l.remindersChannelAbout,
    );

/// The phone's notifications, as kibuo uses them: asking leave, knowing
/// it, and replacing everything scheduled. Fake in tests.
abstract class Notifier {
  /// Ready, with what to do when a notification is touched while kibuo
  /// runs. Returns the payload of one that opened kibuo, if any.
  Future<String?> start(void Function(String payload) onOpen);

  Future<bool> allowed();

  /// Android's own question (Android 13+); true once allowed.
  Future<bool> ask();

  /// Android's settings for kibuo's notifications.
  Future<void> openSettings();

  /// Whether the phone's battery saver leaves kibuo free to remind.
  Future<bool> batteryFree();

  /// kibuo's page in the phone's settings, where its battery is set.
  Future<void> openBatterySettings();

  /// The test notification of the guide (PRODUCT, 7 December 2026), kept
  /// when the reminders are scheduled again.
  Future<void> test(Notice notice, AppLocalizations l);

  /// Everything scheduled before is replaced by [notices]; Android's
  /// settings then name kibuo's channels in [l]'s language.
  Future<void> replace(List<Notice> notices, AppLocalizations l);
}

/// The real one, on Android's notifications.
class LocalNotifier implements Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  static const _device = MethodChannel('kibuo/device');
  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  // The icon and kibuo green, the circle behind it in the shade of Android
  // 12 to 15 (BRAND, « Icône des notifications »).
  static NotificationDetails _details(AppLocalizations l) {
    final channel = reminderChannel(l);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        icon: 'ic_notification',
        color: KibuoPalette.day.accent,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
  }

  /// Android names a channel once, when its first notification shows: the
  /// ones already there are named again, in case kibuo's language changed
  /// since. Android then changes only their name and description.
  Future<void> _name(AppLocalizations l) async {
    final android = _android;
    if (android == null) return;
    final there = {
      for (final c
          in await android.getNotificationChannels() ??
              const <AndroidNotificationChannel>[])
        c.id,
    };
    for (final channel in [reminderChannel(l), backupChannel(l)]) {
      if (there.contains(channel.id)) {
        await android.createNotificationChannel(channel);
      }
    }
  }

  @override
  Future<String?> start(void Function(String payload) onOpen) async {
    try {
      return await _start(onOpen);
      // Without the plugin (tests, other platforms): no notifications.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      return null;
    }
  }

  Future<String?> _start(void Function(String payload) onOpen) async {
    if (!_ready) {
      tz_data.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } on Exception {
        // An unknown zone: universal time, a few hours off at worst.
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (r.payload case final p?) onOpen(p);
        },
      );
      _ready = true;
    }
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp == true
        ? launch?.notificationResponse?.payload
        : null;
  }

  @override
  Future<bool> allowed() async =>
      _ready && (await _android?.areNotificationsEnabled() ?? false);

  @override
  Future<bool> ask() async =>
      _ready && (await _android?.requestNotificationsPermission() ?? false);

  @override
  Future<void> openSettings() async {
    try {
      await _device.invokeMethod<bool>('notificationSettings');
    } on MissingPluginException {
      // Not on Android.
    }
  }

  @override
  Future<bool> batteryFree() async {
    try {
      return await _device.invokeMethod<bool>('batteryFree') ?? true;
    } on MissingPluginException {
      return true;
    }
  }

  @override
  Future<void> openBatterySettings() async {
    try {
      await _device.invokeMethod<bool>('batterySettings');
    } on MissingPluginException {
      // Not on Android.
    }
  }

  @override
  Future<void> test(Notice notice, AppLocalizations l) async {
    if (!_ready) return;
    await _plugin.zonedSchedule(
      id: testNoticeId,
      scheduledDate: tz.TZDateTime.from(notice.at, tz.local),
      notificationDetails: _details(l),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: notice.title,
      body: notice.body,
      payload: notice.payload,
    );
  }

  @override
  Future<void> replace(List<Notice> notices, AppLocalizations l) async {
    if (!_ready) return;
    await _name(l);
    // Everything but the guide's test notification, still to come, and a
    // failed automatic backup's notice, which stays until it is touched or
    // a backup works.
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (pending.id != testNoticeId) await _plugin.cancel(id: pending.id);
    }
    for (final shown
        in await _android?.getActiveNotifications() ??
            const <ActiveNotification>[]) {
      if (shown.id case final id? when id != autoBackupNoticeId) {
        await _plugin.cancel(id: id, tag: shown.tag);
      }
    }
    for (final n in notices) {
      await _plugin.zonedSchedule(
        id: n.id,
        scheduledDate: tz.TZDateTime.from(n.at, tz.local),
        notificationDetails: _details(l),
        // Inexact: no special permission. Android 12+ promises them within
        // the hour, often a few minutes; Doze and the battery saver can
        // hold them longer (docs/backlog/notifications-marques.md).
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        body: n.body,
        payload: n.payload,
      );
    }
  }
}
