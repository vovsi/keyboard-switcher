import AppKit
import ServiceManagement

final class SettingsWindowController: NSWindowController {
    private var launchAtLoginCheckbox: NSButton!

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 220),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Settings"
        window.center()
        window.isReleasedWhenClosed = false
        self.init(window: window)
        buildContent()
    }

    func show() {
        refresh()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func refresh() {
        launchAtLoginCheckbox.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func buildContent() {
        guard let window = window else { return }

        let checkbox = NSButton(
            checkboxWithTitle: "Launch at login",
            target: self,
            action: #selector(toggleLaunchAtLogin)
        )
        checkbox.state = SMAppService.mainApp.status == .enabled ? .on : .off
        checkbox.translatesAutoresizingMaskIntoConstraints = false
        launchAtLoginCheckbox = checkbox

        let accessibilityButton = NSButton(
            title: "Open Accessibility Settings…",
            target: self,
            action: #selector(openAccessibilitySettings)
        )
        accessibilityButton.bezelStyle = .rounded
        accessibilityButton.translatesAutoresizingMaskIntoConstraints = false

        let inputMonitoringButton = NSButton(
            title: "Open Input Monitoring Settings…",
            target: self,
            action: #selector(openInputMonitoringSettings)
        )
        inputMonitoringButton.bezelStyle = .rounded
        inputMonitoringButton.translatesAutoresizingMaskIntoConstraints = false

        let inputSourcesButton = NSButton(
            title: "Open Keyboard Input Sources…",
            target: self,
            action: #selector(openInputSourcesSettings)
        )
        inputSourcesButton.bezelStyle = .rounded
        inputSourcesButton.translatesAutoresizingMaskIntoConstraints = false

        let contentView = NSView(frame: window.contentLayoutRect)
        contentView.addSubview(checkbox)
        contentView.addSubview(accessibilityButton)
        contentView.addSubview(inputMonitoringButton)
        contentView.addSubview(inputSourcesButton)

        NSLayoutConstraint.activate([
            checkbox.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            checkbox.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),

            accessibilityButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            accessibilityButton.topAnchor.constraint(equalTo: checkbox.bottomAnchor, constant: 20),

            inputMonitoringButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            inputMonitoringButton.topAnchor.constraint(equalTo: accessibilityButton.bottomAnchor, constant: 12),

            inputSourcesButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            inputSourcesButton.topAnchor.constraint(equalTo: inputMonitoringButton.bottomAnchor, constant: 12),
        ])

        window.contentView = contentView
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if launchAtLoginCheckbox.state == .on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSAlert(error: error).runModal()
            refresh()
        }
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
}
