import 'dart:async';

import 'package:brisk/firebase_options.dart';
import 'package:brisk/src/app/app.dart';
import 'package:brisk/src/features/reminders/data/reminder_worker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  unawaited(
    scheduleBackgroundReminderSync().catchError((Object error) {
      debugPrint('Could not register background reminder sync: $error');
    }),
  );
  runApp(const ProviderScope(child: BriskApp()));
}
