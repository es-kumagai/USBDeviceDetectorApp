# USB Device Detector

USB Device Detector is a macOS menu bar utility that mutes selected CoreAudio inputs when a named USB device is removed and unmutes them when it is connected. It can also request that configured applications quit when the Mac goes to sleep. The Activity Log displays messages for these events.

Use macOS 26 or later and an audio input with a writable CoreAudio mute control. Before launching the app, set `Trigger Device Name` inside the `USB Detection` preference dictionary and use `Device Matching Patterns` to limit which inputs the app can change. An empty pattern list allows every input with a writable mute control. Restart the app after editing its preferences. See the [configuration guide](Developer/Configuration.md) for the exact keys and an example.

## Using the Menu Bar App

Open the app to start monitoring USB devices and app state. Use the cable icon in the menu bar to open **Settings**, view the **Activity Log**, or **Quit**. Closing either window leaves monitoring active.

In **Settings**, enable **Open at Login** to start the app when you sign in. If macOS asks for approval, use **Open Login Items Settings** and allow the app there. Settings also shows the version and build number.

## Observing a USB Device

Use **Settings** → **Show Preferences in Finder** to locate the app's sandboxed UserDefaults plist. Finder opens the containing folder if the file has yet to be created.

Release uses the preferences domain `jp.ez-net.USBDeviceDetectorApp`. The Debug build uses `jp.ez-net.USBDeviceDetectorApp-Debug` and has its own preferences and login item.

## Build Configuration

For building from source and maintaining the project, see the [developer guide](Developer/README.md).
