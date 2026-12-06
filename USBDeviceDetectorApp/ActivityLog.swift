//
//  ActivityLog.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/24.
//

import AppKit

/// Posts an activity message to the shared workspace notification center.
///
/// - Parameter message: The display text, which may contain multiple lines.
func activityLog(_ message: String) {

    let log = ActivityLog(message: message)
    
    ActivityLogNotification(log: log).post(to: NSWorkspace.shared.notificationCenter)
}

/// Posts a heading and the formatted descriptions produced by the result builder.
///
/// - Parameters:
///   - label: The heading before the indented descriptions.
///   - options: The builder evaluated once to produce the description text.
func activityLog(label: String, @ActivityLogOptionDescriptions options: () -> String) {
    
    activityLog("\(label):\n\(options())")
}

/// The display text for one activity notification.
///
/// The publisher sends this value to observers, which can append its text to the in-memory log view.
struct ActivityLog {
    
    /// The text to display, including any line breaks and indentation supplied by the publisher.
    var message: String
}

/// Convenience construction from a message string.
extension ActivityLog {
    
    /// Creates an activity entry with the supplied display text.
    ///
    /// - Parameter message: The text to store verbatim.
    init(_ message: String) {
        
        self.init(message: message)
    }
}
