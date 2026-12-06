//
//  AppDelegate.swift
//  USBDeviceDetector
//
//  Created by Tomohiro Kumagai on 2021/11/14.
//

import Cocoa
import USBDeviceDetector
import ApplicationStateDetector

/// The application entry point for menu bar commands, device events, and workspace events.
///
/// The delegate owns the configuration, the audio controller, and both detectors. It maps each event to a requested
/// input mute state or to the configured sleep-time application termination requests.
/// The detectors remain active while the settings and log windows are closed.
@main
@objcMembers
class AppDelegate: NSObject, NSApplicationDelegate {

    /// The preferences snapshot loaded when the delegate is created. Invalid serialized values can terminate the app.
    var configuration = try! Configuration()
    /// The audio controller seeded from the current mute-capable devices. A thrown enumeration error terminates initialization.
    var mutableAudioDeviceController = try! MutableAudioDeviceController()
    /// The IOKit-backed USB detector whose notifications use the shared workspace center.
    var usbDeviceDetector = USBDeviceDetector(notificationCenter: NSWorkspace.shared.notificationCenter)
    /// The detector for workspace power and sleep events.
    var applicationStateDetector = ApplicationStateDetector()

    /// The menu bar item retained for the lifetime of the app.
    private var statusItem: NSStatusItem?

    /// The settings window, created on first use and reused on subsequent requests.
    private lazy var settingsWindowController = SettingsWindowController()

    /// The log window, loaded at launch so its view receives startup logs.
    private lazy var activityLogWindowController = NSStoryboard(name: "Main", bundle: nil)
        .instantiateController(withIdentifier: "ActivityLogWindow") as? NSWindowController

    /// The display name from the bundle's localized metadata.
    private var displayName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "USB Device Detector"
    }
    
    /// Installs the menu bar item, starts monitoring, and sets the initial input mute state without showing windows.
    ///
    /// The initial comparison uses the selected CoreAudio device names. An enumeration error reported by the audio
    /// controller ends the app through `fatalError`.
    ///
    /// - Parameter aNotification: The AppKit launch notification. Its payload is unused.
    func applicationDidFinishLaunching(_ aNotification: Notification) {

        let appName = displayName
        if let applicationMenu = NSApp.mainMenu?.items.first {
            applicationMenu.title = appName
            applicationMenu.submenu?.title = appName
        }

        let logWindow = activityLogWindowController?.window
        logWindow?.isRestorable = false
        logWindow?.title = appName
        _ = logWindow?.contentViewController?.view
        installStatusItem()

        mutableAudioDeviceController.deviceMatchingPatterns = configuration.usbDetection.deviceMatchingPatterns
        
        configuration.usbDetection.deviceMatchingPatterns = mutableAudioDeviceController.deviceMatchingPatterns

        usbDeviceDetector.delegate = self
        applicationStateDetector.delegate = self
        
        activityLog(label: "Matching patterns") {
            configuration.usbDetection.deviceMatchingPatterns
        }
            
        activityLog(label: "Terminations") {
            configuration.appStateDetection.terminations
        }
            
        do {

            let devices = try mutableAudioDeviceController.currentTargetDevices
            let deviceNames = devices.map(\.name)
            
            activityLog(label: "Current target devices") {
                deviceNames
            }
            
            switch isTriggerDeviceExists(in: deviceNames) {
                
            case true:
                try mutableAudioDeviceController.unmuteAll()
                
            case false:
                try mutableAudioDeviceController.muteAll()
            }
        }
        catch {
            
            fatalError(error.localizedDescription)
        }
    }

    /// Clears both detector delegate references during app termination.
    ///
    /// - Parameter aNotification: The AppKit termination notification. Its payload is unused.
    func applicationWillTerminate(_ aNotification: Notification) {

        usbDeviceDetector.delegate = nil
        applicationStateDetector.delegate = nil
    }

    /// Reports support for AppKit's secure state restoration.
    ///
    /// - Parameter app: The AppKit application requesting the capability.
    /// - Returns: Always `true`.
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    /// Activate the app and show its settings window.
    ///
    /// - Parameter sender: The menu item that requested settings.
    @IBAction func showSettings(_ sender: Any?) {
        NSApp.activate()
        settingsWindowController.showWindow(sender)
    }

    /// Activate the app and show the existing activity log window.
    ///
    /// - Parameter sender: The menu item that requested the log.
    @IBAction func showActivityLog(_ sender: Any?) {
        NSApp.activate()
        activityLogWindowController?.showWindow(sender)
    }

    /// Install the icon and connect the commands available from the menu bar.
    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = NSImage(systemSymbolName: "cable.connector", accessibilityDescription: displayName)
        image?.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = displayName

        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings(_:)), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "Activity Log", action: #selector(showActivityLog(_:)), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        item.menu = menu
        statusItem = item
    }
}

/// Name matching shared by startup and USB event handling.
extension AppDelegate {

    /// Checks whether a sequence contains the configured trigger name.
    ///
    /// - Parameter deviceNames: The sequence of names to check with exact string comparison.
    /// - Returns: `true` if a name matches. Returns `false` for an unset trigger or no match.
    func isTriggerDeviceExists<Devices: Sequence>(in deviceNames: Devices) -> Bool where Devices.Element == String {
        
        guard let deviceName = configuration.usbDetection.triggerDeviceName else {
            
            return false
        }
        
        return deviceNames.contains(deviceName)
    }
    
    /// Checks whether any supplied USB device has the configured trigger name.
    ///
    /// - Parameter devices: The USB devices whose names are read before the comparison.
    /// - Returns: `true` if a USB name matches. Returns `false` for an unset trigger or no match.
    func isTriggerDeviceExists<Devices: Sequence>(in devices: Devices) -> Bool where Devices.Element == USBDevice {
        
        isTriggerDeviceExists(in: devices.map(\.name))
    }
    
    /// Checks whether any supplied CoreAudio device has the configured trigger name.
    ///
    /// - Parameter devices: The devices whose name properties are read before the comparison. A failed property read can terminate the app.
    /// - Returns: `true` if a CoreAudio name matches. Returns `false` for an unset trigger or no match.
    func isTriggerDeviceExists<Devices: Sequence>(in devices: Devices) -> Bool where Devices.Element == AudioDevice {
        
        isTriggerDeviceExists(in: devices.map(\.name))
    }
}

/// Refreshes the audio-device candidates in response to USB changes.
extension AppDelegate : USBDeviceDetectorDelegate {
    
    /// Logs USB additions and starts a task to refresh the targets and set the mute state.
    ///
    /// When the added batch includes the trigger, the task requests unmute. Otherwise it reapplies the last requested
    /// state. Errors thrown by the controller are printed to standard output.
    ///
    /// - Parameters:
    ///   - detector: The USB detector delivering the event.
    ///   - devices: The added devices whose names are logged and checked for the trigger.
    func usbDeviceDetector(_ detector: USBDeviceDetector, devicesDidAdd devices: USBDevices) {

        activityLog(label: "Devices have been added") {
            devices.map(\.name)
        }
        
        let isTriggerDeviceExists = isTriggerDeviceExists(in: devices)

        Task {
            
            do {
                
                try mutableAudioDeviceController.updateTargetDeviceIDsByCurrentMutableDevices()
                
                if isTriggerDeviceExists {
                    try mutableAudioDeviceController.unmuteAll()
                } else {
                    try mutableAudioDeviceController.updateMuteState()
                }
            }
            catch {
                
                print("Failed to mute devices: \(error.localizedDescription)")
            }
        }
    }
    
    /// Logs USB removals and starts a task to refresh the targets and set the mute state.
    ///
    /// When the removed batch includes the trigger, the task requests mute. Otherwise it reapplies the last requested
    /// state. Errors thrown by the controller are posted to the activity log.
    ///
    /// - Parameters:
    ///   - detector: The USB detector delivering the event.
    ///   - devices: The removed devices whose names are logged and checked for the trigger.
    func usbDeviceDetector(_ detector: USBDeviceDetector, devicesDidRemove devices: USBDevices) {
        
        activityLog(label: "Devices have been removed") {
            devices.map(\.name)
        }

        let isTriggerDeviceExists = isTriggerDeviceExists(in: devices)
        
        Task {
            
            do {
                
                try mutableAudioDeviceController.updateTargetDeviceIDsByCurrentMutableDevices()
                
                if isTriggerDeviceExists {
                    try mutableAudioDeviceController.muteAll()
                } else {
                    try mutableAudioDeviceController.updateMuteState()
                }
            }
            catch {
                
                activityLog("Failed to unmute devices: \(error.localizedDescription)")
            }
        }
    }
}

/// Handles the forwarded workspace events and their activity messages.
extension AppDelegate : ApplicationStateDetectorDelegate {

    /// Logs an impending workspace power-off.
    ///
    /// - Parameter detector: The detector forwarding the event.
    func applicationStateDetectorWillPowerOff(_ detector: ApplicationStateDetector) {
        
        activityLog("The application will power off.")
    }
    
    /// Logs impending Mac sleep and requests termination of configured applications.
    ///
    /// Requests are sent in configuration order and do not wait for termination. Processing returns early if an item
    /// has no running instances or its first instance has no localized name.
    ///
    /// - Parameter detector: The detector forwarding the event.
    func applicationStateDetectorWillSleep(_ detector: ApplicationStateDetector) {
        
        activityLog("The application will sleep.")
        
        for termination in configuration.appStateDetection.terminations {
            
            let runningApplications = NSRunningApplications(withBundleIdentifier: termination.bundleIdentifier)
            
            guard let applicationName = runningApplications.first?.localizedName else {
                
                return
            }
            
//            do {

                switch termination.force {
                    
                case true:
                    activityLog("Invoke force termination to \(applicationName)")
//                    try runningApplications.forceTerminateWithWaitingUntilDone()
                    runningApplications.forceTerminate()
                    
                case false:
                    activityLog("Invoke normal termination to \(applicationName)")
//                    try runningApplications.terminateWithWaitingUntilDone()
                    runningApplications.terminate()
                }
//            }
//            catch let error as CancellationError {
//
//                activityLog("Termination process was cancelled: \(error.localizedDescription)")
//            }
//            catch {
//
//                fatalError(error.localizedDescription)
//            }
        }
    }
    
    /// Logs that the Mac woke from sleep.
    ///
    /// - Parameter detector: The detector forwarding the event.
    func applicationStateDetectorDidWake(_ detector: ApplicationStateDetector) {
        
        activityLog("The application did wake.")
    }
    
    /// Logs that the screen went to sleep.
    ///
    /// - Parameter detector: The detector forwarding the event.
    func applicationStateDetectorScreenDidSleep(_ detector: ApplicationStateDetector) {
        
        activityLog("The screen did sleep.")
    }

    /// Logs that the screen woke.
    ///
    /// - Parameter detector: The detector forwarding the event.
    func applicationStateDetectorScreenDidWake(_ detector: ApplicationStateDetector) {
        
        activityLog("The screen did wake.")
    }
}
