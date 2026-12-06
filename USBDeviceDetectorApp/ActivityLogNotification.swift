//
//  ActivityLogNotification.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/24.
//

import Ocean

/// A typed notification carrying one activity entry.
///
/// Producers post the notification to the shared workspace notification center, where the log view controller observes it.
struct ActivityLogNotification : NotificationProtocol {
    
    /// The entry to display when a receiver handles the notification.
    var log: ActivityLog
}
