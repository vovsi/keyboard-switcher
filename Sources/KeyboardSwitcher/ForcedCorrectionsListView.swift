import AppKit

/// List editor for `ForcedCorrection` pairs: a two-column table plus two
/// entry fields (word / desired translation) and an add/remove button. Used
/// in Settings for words that should always be corrected but currently
/// aren't picked up by the dictionary-rank logic.
final class ForcedCorrectionsListView: NSView, NSTableViewDataSource, NSTableViewDelegate {
    private let tableView = NSTableView()
    private let fromField = NSTextField()
    private let toField = NSTextField()
    private let removeButton = NSButton()

    private var items: [ForcedCorrection] = []
    var onAdd: ((String, String) -> Bool)?
    var onRemove: ((ForcedCorrection) -> Void)?

    convenience init(title: String) {
        self.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        buildContent(title: title)
    }

    func setItems(_ items: [ForcedCorrection]) {
        self.items = items
        tableView.reloadData()
        removeButton.isEnabled = false
    }

    private func buildContent(title: String) {
        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = .boldSystemFont(ofSize: 12)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let fromColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("from"))
        fromColumn.title = "Word"
        fromColumn.width = 160
        let toColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("to"))
        toColumn.title = "Translation"
        toColumn.width = 160
        tableView.addTableColumn(fromColumn)
        tableView.addTableColumn(toColumn)
        tableView.dataSource = self
        tableView.delegate = self

        let scrollView = NSScrollView()
        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        fromField.placeholderString = "Word…"
        fromField.translatesAutoresizingMaskIntoConstraints = false
        fromField.target = self
        fromField.action = #selector(addTapped)

        toField.placeholderString = "Should become…"
        toField.translatesAutoresizingMaskIntoConstraints = false
        toField.target = self
        toField.action = #selector(addTapped)

        let addButton = NSButton(title: "Add", target: self, action: #selector(addTapped))
        addButton.bezelStyle = .rounded
        addButton.translatesAutoresizingMaskIntoConstraints = false

        removeButton.title = "Remove"
        removeButton.bezelStyle = .rounded
        removeButton.target = self
        removeButton.action = #selector(removeTapped)
        removeButton.isEnabled = false
        removeButton.translatesAutoresizingMaskIntoConstraints = false

        let entryStack = NSStackView(views: [fromField, toField, addButton])
        entryStack.orientation = .horizontal
        entryStack.spacing = 6
        entryStack.distribution = .fillEqually
        entryStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(titleLabel)
        addSubview(scrollView)
        addSubview(entryStack)
        addSubview(removeButton)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor),

            scrollView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.heightAnchor.constraint(equalToConstant: 90),

            entryStack.topAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: 6),
            entryStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            entryStack.trailingAnchor.constraint(equalTo: trailingAnchor),

            removeButton.topAnchor.constraint(equalTo: entryStack.bottomAnchor, constant: 6),
            removeButton.leadingAnchor.constraint(equalTo: leadingAnchor),
            removeButton.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @objc private func addTapped() {
        let from = fromField.stringValue
        let to = toField.stringValue
        guard onAdd?(from, to) == true else { return }
        let normalizedFrom = from.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedTo = to.trimmingCharacters(in: .whitespacesAndNewlines)
        fromField.stringValue = ""
        toField.stringValue = ""
        items.append(ForcedCorrection(from: normalizedFrom, to: normalizedTo))
        tableView.reloadData()
    }

    @objc private func removeTapped() {
        let row = tableView.selectedRow
        guard row >= 0, row < items.count else { return }
        let item = items[row]
        onRemove?(item)
        items.remove(at: row)
        tableView.reloadData()
        removeButton.isEnabled = false
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        removeButton.isEnabled = tableView.selectedRow >= 0
    }

    func numberOfRows(in tableView: NSTableView) -> Int { items.count }

    func tableView(_ tableView: NSTableView, objectValueFor tableColumn: NSTableColumn?, row: Int) -> Any? {
        guard let id = tableColumn?.identifier.rawValue else { return nil }
        let item = items[row]
        return id == "from" ? item.from : item.to
    }
}
