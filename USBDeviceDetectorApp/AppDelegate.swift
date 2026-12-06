//
//  AppDelegate.swift
//  USBDeviceDetector
//
//  Created by Tomohiro Kumagai on 2021/11/14.
//

import Cocoa
import USBDeviceDetector
import ApplicationStateDetector

/// The application lifecycle and menu bar entry points.
///
/// Owns the two detectors and keeps their lifetime independent of the settings and log windows.
@main
@objcMembers
class AppDelegate: NSObject, NSApplicationDelegate {

    var configuration = try! Configuration()
    var mutableAudioDeviceController = try! MutableAudioDeviceController()
    var usbDeviceDetector = USBDeviceDetector(notificationCenter: NSWorkspace.shared.notificationCenter)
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
    
    /// Start monitoring and install the menu bar item without opening windows.
    ///
    /// - Parameter aNotification: The application launch notification.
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

    func applicationWillTerminate(_ aNotification: Notification) {

        usbDeviceDetector.delegate = nil
        applicationStateDetector.delegate = nil
    }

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

extension AppDelegate {

    func isTriggerDeviceExists<Devices: Sequence>(in deviceNames: Devices) -> Bool where Devices.Element == String {
        
        guard let deviceName = configuration.usbDetection.triggerDeviceName else {
            
            return false
        }
        
        return deviceNames.contains(deviceName)
    }
    
    func isTriggerDeviceExists<Devices: Sequence>(in devices: Devices) -> Bool where Devices.Element == USBDevice {
        
        isTriggerDeviceExists(in: devices.map(\.name))
    }
    
    func isTriggerDeviceExists<Devices: Sequence>(in devices: Devices) -> Bool where Devices.Element == AudioDevice {
        
        isTriggerDeviceExists(in: devices.map(\.name))
    }
}

extension AppDelegate : USBDeviceDetectorDelegate {
    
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

extension AppDelegate : ApplicationStateDetectorDelegate {

    func applicationStateDetectorWillPowerOff(_ detector: ApplicationStateDetector) {
        
        activityLog("The application will power off.")
    }
    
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
    
    func applicationStateDetectorDidWake(_ detector: ApplicationStateDetector) {
        
        activityLog("The application did wake.")
    }
    
    func applicationStateDetectorScreenDidSleep(_ detector: ApplicationStateDetector) {
        
        activityLog("The screen did sleep.")
    }

    func applicationStateDetectorScreenDidWake(_ detector: ApplicationStateDetector) {
        
        activityLog("The screen did wake.")
    }
}
