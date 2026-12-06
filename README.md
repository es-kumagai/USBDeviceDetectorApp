# USBDeviceDetectorApp

USBDeviceDetectorApp is a macOS utility that mutes selected CoreAudio inputs when a named USB device is removed and unmutes them when it is connected. It can also request that configured applications quit when the Mac goes to sleep. The main window displays activity messages for these events.

Use macOS 12 or later and an audio input with a writable CoreAudio mute control. Before launching the app, set `Trigger Device Name` inside the `USB Detection` preference dictionary and use `Device Matching Patterns` to limit which inputs the app can change. An empty pattern list allows every input with a writable mute control. Restart the app after editing its preferences. See the [configuration guide](Developer/Configuration.md) for the exact keys and an example.

For building from source and maintaining the project, see the [developer guide](Developer/README.md).
