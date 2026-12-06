# Native Android siren - files to paste into FlutLab

The three files in this folder are the Android side of the alarm. They are **not**
inside the app's `android/` folder here because FlutLab generates that folder
inside the online project; these are the exact contents to paste into it.

After pasting, the phone alarm is a real two-tone `ToneGenerator` siren on the
alarm audio stream, with a light vibrating pulse (400 ms buzz, 500 ms pause)
under it - no audio package, no audio asset.

---

## 1. Find your package name

In FlutLab's Explorer open:

```
android/app/src/main/kotlin/<something>/MainActivity.kt
```

(older templates may use `android/app/src/main/java/<something>/MainActivity.kt`)

Read the first line: `package com.example.emergency` (the exact value depends on
your Flutter/FlutLab template). Everything below uses that folder, and every
`.kt` file must start with that same `package ...` line.

## 2. Add `AlarmSiren.kt`

Path - same folder as the existing `MainActivity.kt`:

```
android/app/src/main/kotlin/<your package path>/AlarmSiren.kt
```

Paste the contents of `android_native/AlarmSiren.kt` from this project and
change its first line to your real package, e.g.:

```kotlin
package com.example.emergency
```

## 3. Replace `MainActivity.kt`

Path:

```
android/app/src/main/kotlin/<your package path>/MainActivity.kt
```

Paste `android_native/MainActivity.kt`, again fixing the `package` line. It is
the stock Flutter template plus the `terra/alarm` method channel and a `stop()`
in `onDestroy()`; if your generated file has anything else in it, keep that and
only add the channel block.

## 4. Edit `AndroidManifest.xml`

Path:

```
android/app/src/main/AndroidManifest.xml
```

Two changes - do **not** replace the whole file with the copy here unless it
looks identical, FlutLab may have added entries of its own:

1. Add the VIBRATE permission directly under `<manifest ...>`:

   ```xml
   <uses-permission android:name="android.permission.VIBRATE" />
   ```

2. Make sure the `<application>` tag carries the launcher name:

   ```xml
   <application
       android:label="Terra Security"
       android:name="${applicationName}"
       android:icon="@mipmap/ic_launcher">
   ```

`android:name="${applicationName}"` and the rest of the generated manifest stay
as they are. `android_native/AndroidManifest.xml` in this project is a full
reference copy of a default Flutter manifest with both changes applied.

## 5. Build and test

1. Rebuild the APK in FlutLab (Outputs -> Get my apk).
2. Uninstall the old app on the phone first (the package is cached), then
   install the new APK.
3. Sign in, tap **Enable alarm sound**, then **Test siren**: you should hear a
   two-tone siren *and* feel a light repeating vibration.
4. Raise a critical emergency: the siren starts. Acknowledge it - the siren and
   the vibration stop immediately. Same for Resolve.

The siren is loud by design (90% of the alarm stream). It is stopped when:

- the triggering alert is acknowledged, moved to in progress, or resolved,
- the alarm is silenced from the panel,
- the user signs out,
- the activity is destroyed.

If the Kotlin files are missing, the Dart side falls back to the old system beep
and says so in the alarm card instead of going silent.

## Troubleshooting

| Symptom | Cause |
| --- | --- |
| Alarm card says "The native siren is not in this build..." | `MainActivity.kt` was not replaced, or the package line does not match the folder |
| No sound but vibration works | phone media/alarm volume at zero; `STREAM_ALARM` follows the alarm volume |
| No vibration | VIBRATE permission missing from the manifest, or vibration disabled in phone settings |
| Old app name under the icon | the manifest label was not changed, or the old app was not uninstalled before installing |
