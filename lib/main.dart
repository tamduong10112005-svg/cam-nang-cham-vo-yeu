import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'core/advance.dart';
import 'core/alarm_service.dart';
import 'core/local_store.dart';
import 'core/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LocalStore();
  await store.initialize();
  runApp(LoveCareApp(store: store));
  unawaited(_refreshNotifications(store));
}

Future<void> _refreshNotifications(LocalStore store) async {
  try {
    await Advance.refresh();
    await NotificationService.instance.initialize(
      onBackgroundResponse: alarmActionBackground,
    );
    await AlarmService.instance.rescheduleAlarms(store, preserveOverdue: true);
    await NotificationService.instance.reschedule(store);
  } catch (error) {
    debugPrint('Không làm mới được lịch thông báo: $error');
  }
}
