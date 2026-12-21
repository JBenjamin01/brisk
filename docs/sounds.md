# Sounds

Brisk ships a few short sounds. All of them come from [Freesound](https://freesound.org) under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) (public domain): no attribution is
required, but the authors are credited here. They were trimmed, mixed down to mono, loudness-normalized
(EBU R128, −16 LUFS) and encoded as Ogg Vorbis.

## Reminder sounds (`android/app/src/main/res/raw`)

| Resource | In the app | Source |
|---|---|---|
| `brisk_car_key.ogg` | Car key (default) | [Car Lock](https://freesound.org/s/396448/) by hz37 |
| `brisk_doorbell.ogg` | Doorbell | [Doorbell Notification](https://freesound.org/s/415763/) by TheBuilder15 |
| `brisk_chimes.ogg` | Chimes | [Computer Chimes - Notification](https://freesound.org/s/351879/) by marlonnnnnn |
| `brisk_signal.ogg` | Signal | [Signal-Ring 1](https://freesound.org/s/399315/) by Vendarro |
| `brisk_bell.ogg` | Little bell | [Ding Ding Small Bell](https://freesound.org/s/173932/) by JohnsonBrandEditing (first ding) |

## Alarm sounds (`android/app/src/main/res/raw`)

Short loops: alarm mode repeats them until the reminder is handled.

| Resource | In the app | Source |
|---|---|---|
| `brisk_alarm_beeps.ogg` | Alarm clock (default) | [alarm clock short](https://freesound.org/s/219244/) by ZyryTSounds (first 2 s: the slow pairs of beeps) |
| `brisk_alarm_digital.ogg` | Digital | [Alarm clock beep](https://freesound.org/s/369880/) by SpliceSound (2–4 s) |

The raw resources are only referenced by name from Dart, so `res/raw/keep.xml` keeps them through
release resource shrinking.

## Start sound (`assets/sounds`)

Played in the app when someone records a start, at media volume and without pausing music.

| Asset | In the app | Source |
|---|---|---|
| `engine_start.ogg` | Engine (default) | Crank from [Engine_Start](https://freesound.org/s/421000/) by CogFireStudios, idle from [Car Engine Start](https://freesound.org/s/405322/) by tbsounddesigns; crossfaded and cut to 2 s with a fade-out |

## Custom sounds

A sound picked from the phone's files is copied through MediaStore into `Notifications/Brisk` (or
`Alarms/Brisk` for alarm mode), where
the notification system (another process) can play it. This needs Android 10 or newer; older phones
keep the bundled sounds and the phone's own.

A custom start sound is simply copied into the app's own storage (`start_sound/`), since only the app
plays it; files longer than 5 seconds are cut there.
