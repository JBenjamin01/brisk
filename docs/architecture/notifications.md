# Reminders

## Goal

Notify every household member on the day a car is due, and stop notifying once anyone has started it —
without running a server.

## Design

```mermaid
sequenceDiagram
  participant App as Brisk (foreground)
  participant WM as WorkManager (every ~2 h)
  participant FS as Firestore
  participant OS as Android notifications

  App->>FS: listen to cars
  FS-->>App: snapshot
  App->>OS: cancel all · schedule one alarm per car at reminder time on its due day
  Note over WM: app closed
  WM->>FS: fetch cars (one-shot)
  FS-->>WM: current state
  WM->>OS: reschedule (cancels alarms for cars already started)
```

1. **Scheduling is a pure function of state.** `ReminderPlanner` takes the cars, the reminder time and
   the clock, and returns a list of `PlannedReminder(id, carId, fireAt, kind)`. It is unit tested.
2. **Applying a plan** cancels previously scheduled ids and schedules the new set with
   `flutter_local_notifications` (`zonedSchedule`, exact-while-idle when permitted, inexact otherwise).
3. **Triggers:** every cars snapshot while the app runs, app start, device boot, and a periodic
   WorkManager task (~2 h) that signs in, reads the household's cars and maintenance plans once and
   re-applies the plan. If the maintenance log cannot be read, car reminders still go out.

## Kinds

| Kind | When |
|---|---|
| `upcoming` | Optional heads-up the day before the due day, at the reminder time. Off by default. |
| `due` | Due day at the reminder time (default 08:00). Never-started cars count as due from today. |
| `overdue` | Every following day at the reminder time while the car stays overdue. |
| `service` | A maintenance plan's due day (last time done + N months), once, at the reminder time. No buttons. |

Each car gets one reminder per day, starting on the first day that needs action and covering three more
days, so reminders keep coming even if the app is not opened.

Only future moments are planned. A reminder whose time already passed today is **not** fired late,
because the plan is re-applied on every app start and a catch-up rule would notify again each time;
the home screen already shows the car as pending.

Maintenance plans by distance are not notified: the odometer only moves when someone logs an entry,
so the car detail shows them as due instead. A maintenance due day that passed is not repeated either;
the car detail keeps showing it as due until the service is logged.

Notification ids are a stable 31-bit FNV-1a hash of `carId` and the calendar day, so re-applying the
same plan replaces notifications instead of duplicating them.

## Notification buttons

Every reminder carries the car id as payload and two buttons (the day-before heads-up only shows
**I started it**, since the car is not due yet):

| Button | Effect |
|---|---|
| **I started it** | Records a start of the car now, under this device's member name, as if tapped in the app. |
| **Remind me in 1 hour** | Stores a snooze for the car and shows the reminder again an hour later. |

Buttons run without opening the app, in a background isolate started by the notifications plugin
(`onNotificationAction`). It initializes Firebase, does the action, then re-applies the plan like the
periodic task does. A start made offline stays in Firestore's local cache and is sent later.

Snoozes are stored per device in shared preferences (`reminders.snoozes`, car id → time) and are an
input of the planner: a snoozed car gets one extra reminder at the snooze time, with its own stable id,
**only while it still needs starting by then**. Starting the car, here or on another phone, drops the
snooze the next time the plan is applied.

## Permissions (Android 13+)

- `POST_NOTIFICATIONS` requested after onboarding, with an explanation screen first.
- `SCHEDULE_EXACT_ALARM` is optional. Without it Android schedules reminders inexactly and may
  deliver them up to about an hour late (observed `window=+1h` on Android 15); with it they fire on time.
- `RECEIVE_BOOT_COMPLETED` to restore alarms after reboot.

## Settings (per device)

The **Reminders** screen, reached from the bell icon on the home screen:

- switch reminders on or off
- pick the reminder time
- also remind the day before a car is due
- pick the sound (car key by default, other bundled sounds, the phone's, or a file; see [Sounds](../sounds.md))
- pick the vibration (phone default, short, long, insistent, none) and try a sample reminder
- turn on alarm mode and pick its sound (alarm clock, digital, the phone's alarm, or a file)
- allow on-time reminders: opens the system page for exact alarms
- open the notification settings when Brisk notifications are blocked

Settings are stored in shared preferences (`reminders.enabled`, `reminders.hour`, `reminders.minute`,
`reminders.dayBefore`, `reminders.vibration`,
`reminders.sound`, `reminders.customSoundUri`, `reminders.customSoundName`, `reminders.alarmMode`,
`reminders.alarmSound`, `reminders.customAlarmUri`, `reminders.customAlarmName`)
and read by both the app and the background task. Changing them re-applies the plan immediately.

### Notification channels

Android fixes a channel's sound and vibration when the channel is created; an app cannot change them
afterwards. Each combination therefore gets its own channel: `reminders` for the phone's own sound and
vibration (the original channel, so system-level tweaks people made to it survive) and
`reminders.<hash>` otherwise, where the hash is a stable FNV-1a of the sound and vibration.
Applying the plan schedules every reminder on the channel of the current settings and deletes Brisk's
other reminder channels, so the system settings only list the one in use.

### Alarm mode

With alarm mode on, reminders for cars that are due or overdue ring like an alarm clock: they use a
separate `reminders.alarm.<hash>` channel with maximum importance, the alarm audio usage (so they play
at alarm volume and are heard with the ringer on silent) and the `FLAG_INSISTENT` flag, which repeats
the sound until the notification is opened, dismissed or the shade is pulled down. The day-before
heads-up stays a regular notification. Do Not Disturb is not bypassed: that needs a separate
permission and would surprise people who set it on purpose.

## Known limitations

- `compileSdk` is 37 because `flutter_local_notifications` 23 requires it; `minSdk` stays 26.
- Force-stopping the app (Settings → Force stop) removes its alarms and background job until it is
  opened again. Swiping it away from recents does not.
- Aggressive battery managers (some OEMs) may delay the periodic task. The already-scheduled alarm still
  fires; the worst case is a reminder for a car someone started in the last ~2 hours.
- No push from other devices; real-time cancellation would need Cloud Functions + FCM, which requires
  the paid Blaze plan. Tracked as a possible future improvement.
