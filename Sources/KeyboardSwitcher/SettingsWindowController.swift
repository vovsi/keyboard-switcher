import AppKit
import ServiceManagement

final class SettingsWindowController: NSWindowController {
    private var launchAtLoginCheckbox: NSButton!
    private var russianExceptionsList: ExceptionsListView!
    private var englishExceptionsList: ExceptionsListView!
    private var forcedCorrectionsList: ForcedCorrectionsListView!

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 640),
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
        russianExceptionsList.setItems(ExceptionsStore.shared.russianWords,
                                       locked: Set(ExceptionsStore.shared.builtinRussianWords))
        englishExceptionsList.setItems(ExceptionsStore.shared.englishWords,
                                       locked: Set(ExceptionsStore.shared.builtinEnglishWords))
        forcedCorrectionsList.setItems(ExceptionsStore.shared.forcedCorrections)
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

        let exceptionsLabel = NSTextField(labelWithString: "Never auto-correct these words:")
        exceptionsLabel.translatesAutoresizingMaskIntoConstraints = false

        let russianList = ExceptionsListView(title: "Russian")
        russianList.onAdd = { ExceptionsStore.shared.addRussian($0) }
        russianList.onRemove = { ExceptionsStore.shared.removeRussian($0) }
        russianExceptionsList = russianList

        let englishList = ExceptionsListView(title: "English")
        englishList.onAdd = { ExceptionsStore.shared.addEnglish($0) }
        englishList.onRemove = { ExceptionsStore.shared.removeEnglish($0) }
        englishExceptionsList = englishList

        let forcedLabel = NSTextField(labelWithString: "Always correct these words to:")
        forcedLabel.translatesAutoresizingMaskIntoConstraints = false

        let forcedList = ForcedCorrectionsListView(title: "Word → translation")
        forcedList.onAdd = { ExceptionsStore.shared.addForcedCorrection(from: $0, to: $1) }
        forcedList.onRemove = { ExceptionsStore.shared.removeForcedCorrection($0) }
        forcedCorrectionsList = forcedList

        let contentView = NSView(frame: window.contentLayoutRect)
        contentView.addSubview(checkbox)
        contentView.addSubview(accessibilityButton)
        contentView.addSubview(inputMonitoringButton)
        contentView.addSubview(inputSourcesButton)
        contentView.addSubview(exceptionsLabel)
        contentView.addSubview(russianList)
        contentView.addSubview(englishList)
        contentView.addSubview(forcedLabel)
        contentView.addSubview(forcedList)

        let exceptionsListHeight: CGFloat = 173

        NSLayoutConstraint.activate([
            checkbox.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            checkbox.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),

            accessibilityButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            accessibilityButton.topAnchor.constraint(equalTo: checkbox.bottomAnchor, constant: 20),

            inputMonitoringButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            inputMonitoringButton.topAnchor.constraint(equalTo: accessibilityButton.bottomAnchor, constant: 12),

            inputSourcesButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            inputSourcesButton.topAnchor.constraint(equalTo: inputMonitoringButton.bottomAnchor, constant: 12),

            exceptionsLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            exceptionsLabel.topAnchor.constraint(equalTo: inputSourcesButton.bottomAnchor, constant: 24),

            russianList.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            russianList.topAnchor.constraint(equalTo: exceptionsLabel.bottomAnchor, constant: 10),
            russianList.trailingAnchor.constraint(equalTo: contentView.centerXAnchor, constant: -10),
            russianList.heightAnchor.constraint(equalToConstant: exceptionsListHeight),

            englishList.leadingAnchor.constraint(equalTo: contentView.centerXAnchor, constant: 10),
            englishList.topAnchor.constraint(equalTo: exceptionsLabel.bottomAnchor, constant: 10),
            englishList.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            englishList.heightAnchor.constraint(equalToConstant: exceptionsListHeight),

            forcedLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            forcedLabel.topAnchor.constraint(equalTo: russianList.bottomAnchor, constant: 24),

            forcedList.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            forcedList.topAnchor.constraint(equalTo: forcedLabel.bottomAnchor, constant: 10),
            forcedList.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            forcedList.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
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
