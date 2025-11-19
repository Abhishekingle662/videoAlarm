
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'alarm_screen.dart';
import 'notification_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final NotificationService notificationService = NotificationService(); // Single instance

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();

  // Define the callback here
  void onNotificationTapped(NotificationResponse notificationResponse) {
    final payload = notificationResponse.payload;
    if (payload != null && payload.isNotEmpty) {
      navigatorKey.currentState?.pushNamed('/alarm', arguments: payload);
    }
  }

  await notificationService.init(onNotificationTapped: onNotificationTapped);

  // Also check if the app was launched from a notification
  final NotificationAppLaunchDetails? notificationAppLaunchDetails = await notificationService.flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
  final String? initialPayload = notificationAppLaunchDetails?.notificationResponse?.payload;


  runApp(MyApp(initialPayload: initialPayload));
}

class MyApp extends StatelessWidget {
  final String? initialPayload; // To handle terminated state
  const MyApp({super.key, this.initialPayload});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Video Alarm Clock',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        primaryColor: Colors.white,
        hintColor: Colors.white,
        cardColor: Colors.grey[900],
      ),
      home: const HomeScreen(),
      onGenerateRoute: (settings) {
        if (settings.name == '/alarm') {
          final videoPath = settings.arguments as String;
          return MaterialPageRoute(
            builder: (context) => AlarmScreen(videoPath: videoPath),
          );
        }
        // Handle initial route from terminated state
        if (initialPayload != null && initialPayload!.isNotEmpty) {
          return MaterialPageRoute(
            builder: (context) => AlarmScreen(videoPath: initialPayload!),
          );
        }
        return null;
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  TimeOfDay? _alarmTime;
  String? _videoPath;
  bool _isAlarmEnabled = false;
  String _currentTime = '';
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _loadSavedData();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) => _updateTime());
  }


  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _videoPath = prefs.getString('videoPath');
      final alarmHour = prefs.getInt('alarmHour');
      final alarmMinute = prefs.getInt('alarmMinute');
      if (alarmHour != null && alarmMinute != null) {
        _alarmTime = TimeOfDay(hour: alarmHour, minute: alarmMinute);
      }
      _isAlarmEnabled = prefs.getBool('isAlarmEnabled') ?? false;
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('videoPath', _videoPath ?? '');
    if (_alarmTime != null) {
      await prefs.setInt('alarmHour', _alarmTime!.hour);
      await prefs.setInt('alarmMinute', _alarmTime!.minute);
    }
    await prefs.setBool('isAlarmEnabled', _isAlarmEnabled);
  }

  void _updateTime() {
    setState(() {
      _currentTime = DateFormat('HH:mm:ss').format(DateTime.now());
    });
  }

  Future<void> _requestPermissions() async {
     await [Permission.storage, Permission.notification, Permission.scheduleExactAlarm, Permission.accessMediaLocation].request();
  }

  Future<void> _pickVideo() async {
    final pickedFile = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _videoPath = pickedFile.path;
        _saveData();
      });
    }
  }

  Future<void> _pickTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _alarmTime ?? TimeOfDay.now(),
    );
    if (pickedTime != null) {
      setState(() {
        _alarmTime = pickedTime;
        _saveData();
      });
    }
  }

  void _toggleAlarm(bool enabled) {
    if (enabled) {
      if (_videoPath == null || _alarmTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a video and alarm time first.')),
        );
        return;
      }

      final now = tz.TZDateTime.now(tz.local);
      var scheduledTime = tz.TZDateTime(tz.local, now.year, now.month, now.day,
          _alarmTime!.hour, _alarmTime!.minute);
      if (scheduledTime.isBefore(now)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }

      notificationService.scheduleFullScreenAlarm(scheduledTime, _videoPath!); // Correct call
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Alarm set for ${DateFormat('HH:mm').format(scheduledTime)}')),
      );
    } else {
      notificationService.cancelAlarm(); // Correct call
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alarm canceled')),
      );
    }

    setState(() {
      _isAlarmEnabled = enabled;
      _saveData();
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Alarm Clock'),
        backgroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Text(
                _currentTime,
                style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            const SizedBox(height: 32),
            _buildCard(
              icon: Icons.video_library,
              title: 'Video',
              subtitle: _videoPath != null ? File(_videoPath!).path.split('/').last : 'No video selected',
              onTap: _pickVideo,
            ),
            const SizedBox(height: 16),
            _buildCard(
              icon: Icons.alarm,
              title: 'Alarm Time',
              subtitle: _alarmTime != null ? _alarmTime!.format(context) : 'No time set',
              onTap: _pickTime,
            ),
            const SizedBox(height: 32),
            _buildAlarmToggle(),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 40, color: Colors.white),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white70)),
        onTap: onTap,
        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white),
      ),
    );
  }

  Widget _buildAlarmToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Enable Alarm', style: TextStyle(fontSize: 20, color: Colors.white)),
          Transform.scale(
            scale: 1.5,
            child: Switch(
              value: _isAlarmEnabled,
              onChanged: _toggleAlarm,
              activeThumbColor: Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}

