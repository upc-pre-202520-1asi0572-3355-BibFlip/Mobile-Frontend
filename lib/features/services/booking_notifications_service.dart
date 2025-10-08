import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class BookingNotificationService {
  static final BookingNotificationService _instance = BookingNotificationService._internal();
  static final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  factory BookingNotificationService() {
    return _instance;
  }

  BookingNotificationService._internal();

  Future<void> initializeNotifications() async {
    tz_data.initializeTimeZones();

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _flutterLocalNotificationsPlugin.initialize(initSettings);
  }

  Future<void> scheduleBookingReminders({
    required int bookingId,
    required String cubicleNumber,
    required String headquarterName,
    required String bookingDate,
    required String startTime,
  }) async {
    try {
      // Parsear fecha y hora
      final date = DateTime.parse(bookingDate);
      final timeParts = startTime.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      final reservationTime = DateTime(date.year, date.month, date.day, hour, minute);

      // Horarios de notificación: 60, 30, 15, 5 minutos antes
      final reminders = [60, 30, 15, 5];

      for (int i = 0; i < reminders.length; i++) {
        final minutesBefore = reminders[i];
        final notificationTime = reservationTime.subtract(Duration(minutes: minutesBefore));

        // Solo programar si el tiempo es en el futuro
        if (notificationTime.isAfter(DateTime.now())) {
          await _scheduleNotification(
            id: bookingId * 10 + i, // ID único para cada recordatorio
            title: 'Recordatorio de Reserva',
            body: 'Tu reserva en Cubículo #$cubicleNumber ($headquarterName) comienza en $minutesBefore minutos',
            scheduledTime: notificationTime,
            bookingId: bookingId,
          );
        }
      }
    } catch (e) {
      print('Error al programar recordatorios: $e');
    }
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required int bookingId,
  }) async {
    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'booking_reminders',
            'Recordatorios de Reservas',
            channelDescription: 'Notificaciones para recordar reservas próximas',
            importance: Importance.high,
            priority: Priority.high,
            sound: RawResourceAndroidNotificationSound('notification_sound'),
            enableVibration: true,
            playSound: true,
          ),
          iOS: DarwinNotificationDetails(
            sound: 'notification_sound.aiff',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dateAndTime,
      );
    } catch (e) {
      print('Error al programar notificación: $e');
    }
  }

  Future<void> cancelBookingReminders(int bookingId) async {
    try {
      // Cancelar los 4 recordatorios (60, 30, 15, 5 minutos)
      for (int i = 0; i < 4; i++) {
        await _flutterLocalNotificationsPlugin.cancel(bookingId * 10 + i);
      }
    } catch (e) {
      print('Error al cancelar recordatorios: $e');
    }
  }

  Future<void> cancelAllReminders() async {
    try {
      await _flutterLocalNotificationsPlugin.cancelAll();
    } catch (e) {
      print('Error al cancelar todas las notificaciones: $e');
    }
  }
}