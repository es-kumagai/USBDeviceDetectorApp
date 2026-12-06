# USBDeviceDetectorApp

- Start with the [developer guide](Developer/README.md). Read the [configuration contract](Developer/Configuration.md) for preference changes, the [architecture guide](Developer/Architecture.md) for USB, CoreAudio, workspace notifications, and logging, and the [verification guide](Developer/Verification.md) for checks.
- Treat persisted plist keys, types, and defaults as compatibility contracts. Preserve the literal `Fource` key. Use the current Codable types to verify changes to examples or settings. Exercise documented write and restore commands with a disposable plist and verify that unrelated settings are preserved.
- For changes to mute behavior, check launch and USB addition and removal. Before a live check, identify the preferences domain, test devices, and any applications selected for termination. Report static, build, and observed runtime results separately.
- Change pinned SwiftPM revisions, signing settings, or entitlements only as part of work that calls for those changes. Update affected developer guides, declaration comments, and checks in the same change as the behavior.
