//
//  ActivityLogView.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/24.
//

import Cocoa

/// The text view that displays the session's activity messages.
///
/// The view appends messages on the main actor and schedules a scroll after a short delay to let the text view update.
@MainActor
class ActivityLogView: NSTextView {

    /// Appends a message and schedules a scroll to the bottom after approximately 100 milliseconds.
    ///
    /// - Parameter log: The entry to append, preceded by a newline when the view already contains text.
    func appendLog(_ log: ActivityLog) {
        
        if !string.isEmpty {
            
            string.append("\n")
        }
        
        string.append(log.message)

        Task {
            
            try? await Task.sleep(nanoseconds: 100_000_000)
            scrollToEnd()
        }
    }
    
    /// Scrolls the view to the bottom using its current frame height.
    func scrollToEnd() {

        scroll(NSPoint(x: 0, y: frame.height))
    }
}
