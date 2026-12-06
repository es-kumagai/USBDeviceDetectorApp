# USB Device Detector

**Still being implemented.**

This is an application that toggles the mute state of existing audio devices when the USB device specified by name is connected/removed.

## Using the Menu Bar App

USB Device Detector requires macOS 26 or later. Open the app to start monitoring USB devices and app state. Use the cable icon in the menu bar to open **Settings**, view the **Activity Log**, or **Quit**. Closing either window leaves monitoring active.

In **Settings**, enable **Open at Login** to start the app when you sign in. If macOS asks for approval, use **Open Login Items Settings** and allow the app there. Settings also shows the version and build number.

## Observing a USB Device

Use **Settings** → **Show Preferences in Finder** to locate the app's sandboxed UserDefaults plist. Finder opens the containing folder if the file has yet to be created.

The `USB Detection` dictionary contains `Trigger Device Name` and the `Device Matching Patterns` array. Set `Trigger Device Name` to the exact name of the USB device to observe. The app reads these values at launch.

Release uses the preferences domain `jp.ez-net.USBDeviceDetectorApp`. The Debug build uses `jp.ez-net.USBDeviceDetectorApp-Debug` and has its own preferences and login item.

## Build Configuration

The **Set Finder Display Name** build phase writes the English bundle names into the app before signing. Set `APP_DISPLAY_NAME` in the corresponding Xcode build configuration to change the localized name.
