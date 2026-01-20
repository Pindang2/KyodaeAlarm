import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:vibration/vibration.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';
import 'alarm_utils.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void alarmCallback() async {
  debugPrint('Alarm triggered!');

  // 진동 시작 (Android 전용 지속 진동)
  if (Platform.isAndroid) {
    Vibration.vibrate(pattern: [500, 1000, 500, 1000], repeat: 0);
  }

  // 알림 표시
  const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
    'kyodae_alarm_channel',
    'Kyodae Alarm',
    channelDescription: 'Channel for Kyodae Alarm notifications',
    importance: Importance.max,
    priority: Priority.high,
    fullScreenIntent: true,
    ongoing: true,
  );

  const NotificationDetails platformChannelSpecifics =
      NotificationDetails(android: androidPlatformChannelSpecifics);

  await flutterLocalNotificationsPlugin.show(
    0,
    '교대 시간입니다!',
    '29분이 되었습니다. 확인을 눌러 알람을 끄세요.',
    platformChannelSpecifics,
  );

  // 위젯 상태 업데이트
  await HomeWidget.saveWidgetData<bool>('isAlarmSet', false);
  await HomeWidget.updateWidget(
    name: 'AlarmWidgetProvider',
    androidName: 'com.pindang2.kyodae_alarm.AlarmWidgetProvider',
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isAndroid) {
    await AndroidAlarmManager.initialize();
  }

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) async {
      // 알림 클릭 시 진동 중지
      Vibration.cancel();

      // 알람 상태 해제
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isAlarmSet', false);

      // 위젯 상태 업데이트
      await HomeWidget.saveWidgetData<bool>('isAlarmSet', false);
      await HomeWidget.updateWidget(
        name: 'AlarmWidgetProvider',
        androidName: 'com.pindang2.kyodae_alarm.AlarmWidgetProvider',
      );
    },
  );

  runApp(const KyodaeAlarmApp());
}

class KyodaeAlarmApp extends StatelessWidget {
  const KyodaeAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '교대 알람',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AlarmHomePage(),
    );
  }
}

class AlarmHomePage extends StatefulWidget {
  const AlarmHomePage({super.key});

  @override
  State<AlarmHomePage> createState() => _AlarmHomePageState();
}

class _AlarmHomePageState extends State<AlarmHomePage> {
  bool _isAlarmSet = false;
  DateTime? _nextAlarmTime;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadAlarmStatus();
    // 1초마다 상태 체크 (알람 시간이 지나면 스위치 끄기 위함)
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _checkAlarmStatus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadAlarmStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isAlarmSet = prefs.getBool('isAlarmSet') ?? false;
      final alarmMillis = prefs.getInt('nextAlarmTime');
      if (alarmMillis != null) {
        _nextAlarmTime = DateTime.fromMillisecondsSinceEpoch(alarmMillis);
      }
    });
  }

  void _checkAlarmStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final isSet = prefs.getBool('isAlarmSet') ?? false;

    if (isSet != _isAlarmSet) {
      // 외부(QS 등)에서 상태가 변경됨 -> 실제 알람 스케줄링 수행
      _toggleAlarm(isSet);
    }
  }

  Future<void> _toggleAlarm(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    if (value) {
      final nextTime = AlarmUtils.calculateNext29Minute(DateTime.now());

      if (Platform.isAndroid) {
        await AndroidAlarmManager.oneShotAt(
          nextTime,
          0,
          alarmCallback,
          exact: true,
          wakeup: true,
        );
      } else {
        // iOS용 로컬 알림 예약 (간략화)
        // 실제 구현 시 TZDateTime 사용 필요
      }

      await prefs.setBool('isAlarmSet', true);
      await prefs.setInt('nextAlarmTime', nextTime.millisecondsSinceEpoch);

      // 위젯 데이터 저장 및 업데이트
      await HomeWidget.saveWidgetData<bool>('isAlarmSet', true);
      await HomeWidget.saveWidgetData<String>(
          'nextAlarmTime', AlarmUtils.formatDateTime(nextTime));
      await HomeWidget.updateWidget(
        name: 'AlarmWidgetProvider',
        androidName: 'com.pindang2.kyodae_alarm.AlarmWidgetProvider',
      );

      setState(() {
        _isAlarmSet = true;
        _nextAlarmTime = nextTime;
      });
    } else {
      if (Platform.isAndroid) {
        await AndroidAlarmManager.cancel(0);
      }
      Vibration.cancel();
      await prefs.setBool('isAlarmSet', false);

      // 위젯 데이터 저장 및 업데이트
      await HomeWidget.saveWidgetData<bool>('isAlarmSet', false);
      await HomeWidget.updateWidget(
        name: 'AlarmWidgetProvider',
        androidName: 'com.pindang2.kyodae_alarm.AlarmWidgetProvider',
      );

      setState(() {
        _isAlarmSet = false;
        _nextAlarmTime = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('교대 알람'),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
                boxShadow: _isAlarmSet
                    ? [
                        BoxShadow(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 5,
                        )
                      ]
                    : [],
              ),
              child: Icon(
                _isAlarmSet ? Icons.alarm_on : Icons.alarm_off,
                size: 80,
                color: _isAlarmSet
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outline,
              ),
            ),
            const SizedBox(height: 40),
            Text(
              _isAlarmSet ? '알람 예약됨' : '알람 꺼짐',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            if (_isAlarmSet && _nextAlarmTime != null) ...[
              const SizedBox(height: 8),
              Text(
                '다음 알람: ${AlarmUtils.formatDateTime(_nextAlarmTime!)}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
            const SizedBox(height: 40),
            Transform.scale(
              scale: 1.5,
              child: Switch(
                value: _isAlarmSet,
                onChanged: _toggleAlarm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
