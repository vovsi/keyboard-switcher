import AppKit

/// Self-contained list editor: a table of words with an entry field to add
/// new ones and a button to remove the selected one. Used in Settings for
/// the per-language "never auto-correct this word" exception lists.
final class ExceptionsListView: NSView, NSTableViewDataSource, NSTableViewDelegate {
    private let tableView = NSTableView()
    private let textField = NSTextField()
    private let removeButton = NSButton()

    private var items: [String] = []
    /// Built-in words: shown greyed out and not removable.
    private var lockedItems: Set<String> = []
    var onAdd: ((String) -> Bool)?
    var onRemove: ((String) -> Void)?

    convenience init(title: String) {
        self.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        buildContent(title: title)
    }

    func setItems(_ items: [String], locked: Set<String> = []) {
        self.items = items
        self.lockedItems = locked
        tableView.reloadData()
        removeButton.isEnabled = false
    }

    private func buildContent(title: String) {
        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = .boldSystemFont(ofSize: 12)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("word"))
        column.width = 150
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.dataSource = self
        tableView.delegate = self

        let scrollView = NSScrollView()
        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        textField.placeholderString = "Add word…"
        textField.translatesAutoresizingMaskIntoConstraints = false
        textField.target = self
        textField.action = #selector(addTapped)

        let addButton = NSButton(title: "Add", target: self, action: #selector(addTapped))
        addButton.bezelStyle = .rounded
        addButton.translatesAutoresizingMaskIntoConstraints = false

        removeButton.title = "Remove"
        removeButton.bezelStyle = .rounded
        removeButton.target = self
        removeButton.action = #selector(removeTapped)
        removeButton.isEnabled = false
        removeButton.translatesAutoresizingMaskIntoConstraints = false

        let entryStack = NSStackView(views: [textField, addButton])
        entryStack.orientation = .horizontal
        entryStack.spacing = 6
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
        let word = textField.stringValue
        guard onAdd?(word) == true else { return }
        let normalized = word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        textField.stringValue = ""
        items.append(normalized)
        tableView.reloadData()
    }

    @objc private func removeTapped() {
        let row = tableView.selectedRow
        guard row >= 0, row < items.count else { return }
        let word = items[row]
        guard !lockedItems.contains(word) else { return }
        onRemove?(word)
        items.remove(at: row)
        tableView.reloadData()
        removeButton.isEnabled = false
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        let row = tableView.selectedRow
        removeButton.isEnabled = row >= 0 && row < items.count && !lockedItems.contains(items[row])
    }

    func numberOfRows(in tableView: NSTableView) -> Int { items.count }

    func tableView(_ tableView: NSTableView, objectValueFor tableColumn: NSTableColumn?, row: Int) -> Any? {
        items[row]
    }

    func tableView(_ tableView: NSTableView, willDisplayCell cell: Any, for tableColumn: NSTableColumn?, row: Int) {
        guard let cell = cell as? NSTextFieldCell, row < items.count else { return }
        cell.textColor = lockedItems.contains(items[row]) ? .secondaryLabelColor : .labelColor
    }
}
