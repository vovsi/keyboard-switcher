import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let tapManager = EventTapManager()
    private var statusItem: NSStatusItem!
    private var enabledMenuItem: NSMenuItem!
    private var lastFixMenuItem: NSMenuItem!
    private var permissionTimer: Timer?
    private var updateMenuItem: NSMenuItem!
    private lazy var settingsWindowController = SettingsWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        tapManager.fixer.onCorrection = { [weak self] description in
            DispatchQueue.main.async {
                self?.lastFixMenuItem.title = "Last fix: \(description)"
            }
        }
        requestAccessibilityPermissionOnce()
        tryStart()
    }

    /// Shows the system Accessibility consent dialog at most once per
    /// launch. If the user hasn't decided yet, this is what surfaces the
    /// dialog; if permission was already granted or denied, it's a no-op.
    private func requestAccessibilityPermissionOnce() {
        guard !AXIsProcessTrusted() else { return }
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options)
    }

    private func tryStart() {
        if tapManager.start() {
            permissionTimer?.invalidate()
            permissionTimer = nil
            updateStatusIcon(active: true)
        } else {
            updateStatusIcon(active: false)
            // Permission not granted yet. Poll silently (no re-prompting)
            // until the user grants it in System Settings, then start.
            permissionTimer?.invalidate()
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                if self.tapManager.start() {
                    self.permissionTimer?.invalidate()
                    self.permissionTimer = nil
                    self.updateStatusIcon(active: true)
                }
            }
        }
    }

    private func buildMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "KeyboardSwitcher")

        let menu = NSMenu()

        enabledMenuItem = NSMenuItem(title: "Enabled", action: #selector(toggleEnabled), keyEquivalent: "")
        enabledMenuItem.target = self
        enabledMenuItem.state = .on
        menu.addItem(enabledMenuItem)

        lastFixMenuItem = NSMenuItem(title: "No corrections yet", action: nil, keyEquivalent: "")
        lastFixMenuItem.isEnabled = false
        menu.addItem(lastFixMenuItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        updateMenuItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updateMenuItem.target = self
        updateMenuItem.toolTip = "Current build: \(UpdateChecker.shortCommit)"
        menu.addItem(updateMenuItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit KeyboardSwitcher", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func updateStatusIcon(active: Bool) {
        let symbol = active ? "keyboard" : "keyboard.badge.ellipsis"
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "KeyboardSwitcher")
    }

    @objc private func toggleEnabled() {
        tapManager.isEnabled.toggle()
        enabledMenuItem.state = tapManager.isEnabled ? .on : .off
    }

    @objc private func openSettings() {
        settingsWindowController.show()
    }

    // MARK: - Updates

    @objc private func checkForUpdates() {
        updateMenuItem.isEnabled = false
        updateMenuItem.title = "Checking for updates…"

        UpdateChecker.fetchLatestCommit { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.updateMenuItem.isEnabled = true
                self.updateMenuItem.title = "Check for Updates…"

                switch result {
                case .failure(let error):
                    self.showAlert(style: .warning,
                                   title: "Couldn't check for updates",
                                   text: error.localizedDescription)
                case .success(let (info, latest)):
                    if latest.sha == info.commit {
                        self.showAlert(style: .informational,
                                       title: "You're up to date",
                                       text: "Running the latest commit (\(UpdateChecker.shortCommit)).")
                    } else {
                        self.offerUpdate(info: info, latest: latest)
                    }
                }
            }
        }
    }

    private func offerUpdate(info: UpdateChecker.BuildInfo, latest: UpdateChecker.RemoteCommit) {
        let newCommit = String(latest.sha.prefix(7))
        let details = [latest.subject, latest.date.isEmpty ? nil : "Committed: \(latest.date)"]
            .compactMap { $0 }
            .joined(separator: "\n")

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Update available"
        alert.alertStyle = .informational

        if UpdateChecker.canSelfUpdate(info) {
            alert.informativeText = "Installed: \(UpdateChecker.shortCommit)\nLatest: \(newCommit)\n\n\(details)\n\n"
                + "Updating pulls \(info.branch), rebuilds the app from \(info.sourcePath) and relaunches it."
            alert.addButton(withTitle: "Update & Relaunch")
            alert.addButton(withTitle: "Later")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            do {
                try UpdateChecker.performUpdate(info)
                NSApp.terminate(nil)
            } catch {
                showAlert(style: .warning,
                          title: "Couldn't start the update",
                          text: error.localizedDescription)
            }
        } else {
            alert.informativeText = "Installed: \(UpdateChecker.shortCommit)\nLatest: \(newCommit)\n\n\(details)\n\n"
                + "The sources this build came from aren't on this machine, so it can't rebuild itself."
            alert.addButton(withTitle: "Open on GitHub")
            alert.addButton(withTitle: "Close")
            if alert.runModal() == .alertFirstButtonReturn,
               let url = URL(string: "https://github.com/\(info.repoSlug)") {
                NSWorkspace.shared.open(url)
            }
        }
    }

    private func showAlert(style: NSAlert.Style, title: String, text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = style
        alert.messageText = title
        alert.informativeText = text
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
