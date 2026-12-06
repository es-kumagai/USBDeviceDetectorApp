//
//  ApplicationStateDetectorDelegate.swift
//  ApplicationStateDetector
//  
//  Created by Tomohiro Kumagai on 2022/10/07
//  
//

import Foundation

/// A recipient of workspace lifecycle events.
///
/// The detector holds the recipient weakly and forwards events in the notification delivery context.
/// Implement only the callbacks needed by the recipient.
@objc
public protocol ApplicationStateDetectorDelegate {
    
    /// Handles an impending workspace power-off.
    ///
    /// - Parameter detector: The detector forwarding the workspace event.
    @objc optional func applicationStateDetectorWillPowerOff(_ detector: ApplicationStateDetector)

    /// Handles impending Mac sleep.
    ///
    /// - Parameter detector: The detector forwarding the workspace event.
    @objc optional func applicationStateDetectorWillSleep(_ detector: ApplicationStateDetector)

    /// Handles Mac wake.
    ///
    /// - Parameter detector: The detector forwarding the workspace event.
    @objc optional func applicationStateDetectorDidWake(_ detector: ApplicationStateDetector)

    /// Handles screen sleep.
    ///
    /// - Parameter detector: The detector forwarding the workspace event.
    @objc optional func applicationStateDetectorScreenDidSleep(_ detector: ApplicationStateDetector)

    /// Handles screen wake.
    ///
    /// - Parameter detector: The detector forwarding the workspace event.
    @objc optional func applicationStateDetectorScreenDidWake(_ detector: ApplicationStateDetector)
}
