import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let tapManager = EventTapManager()
    private var statusItem: NSStatusItem!
    private var enabledMenuItem: NSMenuItem!
    private var lastFixMenuItem: NSMenuItem!
    private var permissionTimer: Timer?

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

        let accessibilityItem = NSMenuItem(title: "Open Accessibility Settings…", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        accessibilityItem.target = self
        menu.addItem(accessibilityItem)

        let inputMonitoringItem = NSMenuItem(title: "Open Input Monitoring Settings…", action: #selector(openInputMonitoringSettings), keyEquivalent: "")
        inputMonitoringItem.target = self
        menu.addItem(inputMonitoringItem)

        let inputSourcesItem = NSMenuItem(title: "Open Keyboard Input Sources…", action: #selector(openInputSourcesSettings), keyEquivalent: "")
        inputSourcesItem.target = self
        menu.addItem(inputSourcesItem)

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

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    @objc private func openInputMonitoringSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!
        NSWorkspace.shared.open(url)
    }

    @objc private func openInputSourcesSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.keyboard?Keyboard")!
        NSWorkspace.shared.open(url)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
