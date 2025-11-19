
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init({Function(NotificationResponse)? onNotificationTapped}) async { // Add callback parameter
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: onNotificationTapped // Use the callback
    );
  }

  Future<void> scheduleFullScreenAlarm(DateTime scheduledTime, String videoPath) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'video_alarm_channel',
      'Video Alarms',
      channelDescription: 'Channel for video alarm notifications',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      // Using a silent sound so the video provides the audio
      sound: RawResourceAndroidNotificationSound('silence'),
      playSound: true,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.zonedSchedule(
      0, // id
      'Alarm',
      'Time to wake up!',
      tz.TZDateTime.from(scheduledTime, tz.local),
      platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, // Correct property
      payload: videoPath,
    );
  }

  Future<void> cancelAlarm() async {
    await flutterLocalNotificationsPlugin.cancel(0);
  }
}
