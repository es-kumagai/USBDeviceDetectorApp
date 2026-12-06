//
//  ViewController.swift
//  USBDeviceDetector
//
//  Created by Tomohiro Kumagai on 2021/11/14.
//

import Cocoa
import Ocean

/// The storyboard controller for the activity log.
///
/// It observes new activity entries after the view loads and forwards them to the connected text view on the main actor.
class ViewController: NSViewController, NotificationObservable {
    
    /// The storyboard-connected text view used when an activity entry arrives.
    @IBOutlet private(set) var activityLogView: ActivityLogView!
    
    /// The center used by the view's observers, initially the shared workspace notification center.
    var notificationCenter = NSWorkspace.shared.notificationCenter
    /// The activity notification registrations owned by this controller.
    var notificationHandlers = Notification.Handlers()

    /// Releases the notification registrations.
    deinit {
    
        notificationHandlers.releaseAll()
    }
    
    /// Registers the activity observer after the storyboard view has loaded.
    override func viewDidLoad() {
        super.viewDidLoad()

        observe(ActivityLogNotification.self) { [unowned self] notification in
            
            Task { @MainActor in
                
                activityLogView.appendLog(notification.log)
            }
        }
    }

    /// The inherited represented object. Assigning it has no additional effect on the log view.
    override var representedObject: Any? {
        didSet {
        // Update the view, if already loaded.
        }
    }
}

