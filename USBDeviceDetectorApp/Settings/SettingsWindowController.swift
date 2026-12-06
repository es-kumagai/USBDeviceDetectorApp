import AppKit
import ServiceManagement

/// The settings window for the app's login item, preferences file, and version.
///
/// Refreshes the login control from Service Management when the window becomes key so changes
/// made in System Settings are reflected in the app.
final class SettingsWindowController: NSWindowController, NSWindowDelegate {

    /// The control for registering or unregistering the app at login.
    private lazy var loginCheckbox = NSButton(
        checkboxWithTitle: "Open at Login", target: self, action: #selector(changeLoginItem)
    )

    /// The current login item issue, hidden when the service needs no attention.
    private let loginMessage = NSTextField(wrappingLabelWithString: "")

    /// The shortcut to the system's login item controls, shown when approval is needed.
    private lazy var loginItemsButton = NSButton(
        title: "Open Login Items Settings", target: self, action: #selector(openLoginItemsSettings)
    )

    /// Create the reusable settings window without ordering it onscreen.
    convenience init() {
        let size = NSSize(width: 440, height: 228)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: true
        )
        self.init(window: window)
        window.title = "Settings"
        window.isRestorable = false
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = makeContentView(size: size)
        window.center()
        refreshLoginItem()
    }

    /// Read the current login item status when settings gains focus.
    ///
    /// - Parameter notification: The notification for the settings window becoming key.
    func windowDidBecomeKey(_ notification: Notification) {
        refreshLoginItem()
    }

    /// Build the settings controls using the system appearance.
    ///
    /// - Parameter size: The window's content size in points.
    /// - Returns: The settings view with its controls laid out.
    private func makeContentView(size: NSSize) -> NSView {
        let contentView = NSView(frame: NSRect(origin: .zero, size: size))
        let preferencesButton = NSButton(
            title: "Show Preferences in Finder", target: self, action: #selector(showPreferencesInFinder)
        )
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unknown"
        let versionLabel = NSTextField(labelWithString: "Version \(version) (\(build))")
        versionLabel.isSelectable = true
        versionLabel.textColor = .secondaryLabelColor
        loginMessage.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [loginCheckbox, loginMessage, loginItemsButton, preferencesButton, versionLabel])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24)
        ])
        return contentView
    }

    /// Apply the requested login item change and reconcile the control with the resulting system state.
    @objc private func changeLoginItem() {
        let service = SMAppService.mainApp
        let shouldRegister = loginCheckbox.state == .on
        do {
            if shouldRegister {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            refreshLoginItem()
            if !shouldRegister || service.status != .requiresApproval {
                loginMessage.stringValue = "Could not change the login item. Try again."
                loginMessage.isHidden = false
            }
            return
        }
        refreshLoginItem()
    }

    /// Update the checkbox and show system approval or availability information when applicable.
    private func refreshLoginItem() {
        let status = SMAppService.mainApp.status
        loginCheckbox.state = .off
        loginCheckbox.isEnabled = true
        loginMessage.isHidden = true
        loginItemsButton.isHidden = true

        switch status {
        case .enabled:
            loginCheckbox.state = .on
        case .notRegistered, .notFound:
            // A fresh main app can report .notFound before its first registration.
            break
        case .requiresApproval:
            loginCheckbox.state = .on
            loginMessage.stringValue = "Allow this app in Login Items to open it automatically."
            loginMessage.isHidden = false
            loginItemsButton.isHidden = false
        @unknown default:
            loginCheckbox.isEnabled = false
            loginMessage.stringValue = "Could not read the Login Items status."
            loginMessage.isHidden = false
        }
    }

    /// Open the System Settings pane where the user can approve the login item.
    @objc private func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    /// Reveal the preferences plist or open its containing folder before the file has been created.
    @objc private func showPreferencesInFinder() {
        let folder = URL.libraryDirectory.appending(path: "Preferences", directoryHint: .isDirectory)
        let fileManager = FileManager.default
        if let bundleIdentifier = Bundle.main.bundleIdentifier {
            let file = folder.appending(path: "\(bundleIdentifier).plist", directoryHint: .notDirectory)
            if fileManager.fileExists(atPath: file.path) {
                NSWorkspace.shared.activateFileViewerSelecting([file])
                return
            }
        }

        do {
            try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            if NSWorkspace.shared.open(folder) {
                return
            }
        } catch {
            // The settings window reports the same recovery path if the folder cannot be created or opened.
        }

        if let window {
            let alert = NSAlert()
            alert.messageText = "Could not open the preferences folder"
            alert.informativeText = "Try opening this folder in Finder:\n\(folder.path)"
            alert.addButton(withTitle: "Close")
            alert.beginSheetModal(for: window)
        }
    }
}
