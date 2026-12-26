# Android setup

The Android project is already configured. From the project folder, run:

```sh
flutter pub get
flutter run
```

Only run `flutter create --platforms=android .` if the `android/` platform
folder is missing. Review its changes before keeping them, since it can replace
existing Android configuration.

## Notifications and alarms

`android/app/src/main/AndroidManifest.xml` already declares internet, coarse
location, notification, exact alarm, full screen intent, boot, and vibration
permissions. It also registers the scheduled notification, boot, and action
receivers. The main activity can show and turn on the screen for an alarm.

The app asks Android for notification, exact alarm, and full screen intent
access at startup. On the phone, allow notifications and exact alarms in the
app's system settings if Android has not granted them. Exact alarms should be
tested on a real phone; an emulator may handle alarms differently.

`android/app/build.gradle.kts` enables Java 17 core library desugaring, and
`android/app/src/main/res/raw/adhan.mp3` supplies the notification sound.
`android/app/src/main/res/raw/keep.xml` keeps that sound in release builds.

## Home screen widget

The manifest registers `.PrayerWidget` with
`@xml/prayer_widget_info`. Its Kotlin package is
`com.example.azan_app`, matching the Android namespace and application ID.

## Troubleshooting

If alarms still do not appear, open Android app settings and confirm
notifications and Alarms & reminders are allowed. Then open the app once so it
can download prayer times and schedule alarms. The first schedule requires a
location permission or a city and country, and internet access.
