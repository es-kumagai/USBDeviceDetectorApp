//
//  ApplicationStateDetector.swift
//  ApplicationStateDetector
//  
//  Created by Tomohiro Kumagai on 2022/10/07
//  
//

import AppKit
import Ocean

/// A bridge from workspace lifecycle notifications to a delegate.
///
/// The detector registers five observers during initialization and releases their registrations on deinitialization.
/// Its callbacks use the notification delivery context, and the caller owns the delegate.
@objcMembers
open class ApplicationStateDetector : NSObject, NotificationObservable {

    /// The weak recipient of lifecycle callbacks, or `nil` when no delegate is attached.
    public weak var delegate: ApplicationStateDetectorDelegate?
    /// The registrations retained for the lifetime of the detector.
    public private(set) var notificationHandlers = Notification.Handlers()

    /// Creates a detector and registers for power-off, Mac sleep and wake, and screen sleep and wake.
    ///
    /// - Parameter notificationCenter: The center to observe. Defaults to the shared workspace notification center.
    public init(notificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter) {

        super.init()

        observe(notificationNamed: NSWorkspace.willPowerOffNotification, on: notificationCenter, using: deviceWillPowerOff(_:))
        observe(notificationNamed: NSWorkspace.willSleepNotification, on: notificationCenter, using: deviceWillSleep(_:))
        observe(notificationNamed: NSWorkspace.didWakeNotification, on: notificationCenter, using: deviceDidWake(_:))
        observe(notificationNamed: NSWorkspace.screensDidSleepNotification, on: notificationCenter, using: screenDidSleep(_:))
        observe(notificationNamed: NSWorkspace.screensDidWakeNotification, on: notificationCenter, using: screenDidWake(_:))
    }
    
    /// Releases the detector's notification registrations.
    deinit {
        
        notificationHandlers.releaseAll()
    }
}

/// Notification entry points that forward workspace events to the delegate.
extension ApplicationStateDetector {

    /// Notifies the delegate that the workspace reported an impending power-off.
    ///
    /// - Parameter notification: The workspace notification. Its payload is unused.
    open func deviceWillPowerOff(_ notification: Notification) {
        
        delegate?.applicationStateDetectorWillPowerOff?(self)
    }
    
    /// Notifies the delegate that the Mac is about to sleep.
    ///
    /// - Parameter notification: The workspace notification. Its payload is unused.
    open func deviceWillSleep(_ notification: Notification) {

        delegate?.applicationStateDetectorWillSleep?(self)
    }

    /// Notifies the delegate that the Mac woke from sleep.
    ///
    /// - Parameter notification: The workspace notification. Its payload is unused.
    open func deviceDidWake(_ notification: Notification) {
        
        delegate?.applicationStateDetectorDidWake?(self)
    }

    /// Notifies the delegate that the workspace reported screen sleep.
    ///
    /// - Parameter notification: The workspace notification. Its payload is unused.
    open func screenDidSleep(_ notification: Notification) {
        
        delegate?.applicationStateDetectorScreenDidSleep?(self)
    }

    /// Notifies the delegate that the workspace reported screen wake.
    ///
    /// - Parameter notification: The workspace notification. Its payload is unused.
    open func screenDidWake(_ notification: Notification) {
        
        delegate?.applicationStateDetectorScreenDidWake?(self)
    }
}
