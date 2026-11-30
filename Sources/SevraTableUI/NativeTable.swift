import AppKit
import SevraCore
import SwiftUI

final class GridTable: NSTableView {
  var copyAction: (() -> Void)?, pasteAction: (() -> Void)?, selectionAction: (() -> Void)?
  var undoAction: (() -> Void)?, redoAction: (() -> Void)?
  var rowIdentities: [String] = []
  var activeRowID: String?
  var activeColumnID: String?
  var activeColumn: Int {
    get {
      TableCellNavigation.column(
        identity: activeColumnID, columns: tableColumns.map { $0.identifier.rawValue })
    }
    set {
      activeColumnID =
        tableColumns.indices.contains(newValue)
        ? tableColumns[newValue].identifier.rawValue : nil
      needsDisplay = true
    }
  }
  var activeRow: Int {
    TableCellNavigation.row(
      identity: activeRowID, rows: rowIdentities, selected: selectedRowIndexes)
  }
  func focusCell(row: Int, column: Int) {
    guard rowIdentities.indices.contains(row), tableColumns.indices.contains(column) else { return }
    activeRowID = rowIdentities[row]
    activeColumn = column
    if !isRowSelected(row) { selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false) }
    selectionAction?()
    scrollRowToVisible(row)
    scrollColumnToVisible(column)
    needsDisplay = true
  }
  override func mouseDown(with event: NSEvent) {
    let point = convert(event.locationInWindow, from: nil)
    let r = row(at: point)
    let c = column(at: point)
    if c >= 0 { activeColumn = c }
    if rowIdentities.indices.contains(r) { activeRowID = rowIdentities[r] }
    super.mouseDown(with: event)
    selectionAction?()
    needsDisplay = true
    if event.clickCount == 2 { beginCellEditing() }
  }
  /// AppKit can route clicks on selected read-only text through responder validation.
  override func validateProposedFirstResponder(_ responder: NSResponder, for event: NSEvent?)
    -> Bool
  {
    if let event, event.type == .leftMouseDown {
      let point = convert(event.locationInWindow, from: nil)
      let row = row(at: point)
      let column = column(at: point)
      if isRowSelected(row), column >= 0,
        column != activeColumn || row != activeRow
      {
        focusCell(row: row, column: column)
      }
    }
    return super.validateProposedFirstResponder(responder, for: event)
  }
  func beginCellEditing() {
    let row = activeRow
    guard row >= 0,
      let field =
        (view(atColumn: activeColumn, row: row, makeIfNecessary: true) as? NSTableCellView)?
        .textField,
      field.isEditable
    else { return }
    focusCell(row: row, column: activeColumn)
    window?.makeFirstResponder(field)
    field.selectText(nil)
  }
  /// Arrows choose a column; Tab visits editable cells and leaves the grid at its boundary.
  @discardableResult func moveCell(_ delta: Int, editableOnly: Bool) -> Bool {
    guard
      let cell = TableCellNavigation.destination(
        rows: numberOfRows, columns: numberOfColumns,
        current: .init(row: activeRow, column: activeColumn), delta: delta,
        editableOnly: editableOnly,
        isEditable: { cell in
          (self.view(atColumn: cell.column, row: cell.row, makeIfNecessary: true)
            as? NSTableCellView)?
            .textField?.isEditable == true
        })
    else { return false }
    if editableOnly { selectRowIndexes(IndexSet(integer: cell.row), byExtendingSelection: false) }
    focusCell(row: cell.row, column: cell.column)
    if editableOnly { beginCellEditing() }
    return true
  }
  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    guard window?.firstResponder === self, activeRow >= 0, numberOfColumns > 0 else { return }
    NSColor.keyboardFocusIndicatorColor.setStroke()
    let ring = NSBezierPath(
      rect: frameOfCell(atColumn: activeColumn, row: activeRow).insetBy(dx: 1, dy: 1))
    ring.lineWidth = 2
    ring.stroke()
  }
  override func becomeFirstResponder() -> Bool {
    let accepted = super.becomeFirstResponder()
    needsDisplay = true
    return accepted
  }
  override func resignFirstResponder() -> Bool {
    needsDisplay = true
    return super.resignFirstResponder()
  }
  @objc func copy(_ sender: Any?) { copyAction?() }
  @objc func paste(_ sender: Any?) { pasteAction?() }
  @objc func undo(_ sender: Any?) { undoAction?() }
  @objc func redo(_ sender: Any?) { redoAction?() }
  override func keyDown(with event: NSEvent) {
    if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "z" {
      if event.modifierFlags.contains(.shift) { redoAction?() } else { undoAction?() }
      return
    }
    if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "c" {
      copyAction?()
      return
    }
    if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "v" {
      pasteAction?()
      return
    }
    if event.keyCode == 36 || event.keyCode == 76 {
      beginCellEditing()
      return
    }
    let modifiers = event.modifierFlags.intersection([.command, .control, .option])
    if modifiers.isEmpty {
      if event.keyCode == 123 || event.keyCode == 124 {
        _ = moveCell(event.keyCode == 123 ? -1 : 1, editableOnly: false)
        return
      }
      if event.keyCode == 48,
        moveCell(event.modifierFlags.contains(.shift) ? -1 : 1, editableOnly: true)
      {
        return
      }
    }
    super.keyDown(with: event)
  }
}
public struct NativeTable: NSViewRepresentable {
  let page: TablePage
  let onEdit: (RowEdit, Int) -> Void
  let onSelect: ([Item], Int) -> Void
  let onSort: (String, Bool) -> Void
  let onCopy: () -> Void, onPaste: () -> Void
  let onUndo: (() -> Void)?, onRedo: (() -> Void)?
  let editable: Bool
  @AppStorage(ReadingStyle.preference) private var textScale = 1.0

  public init(
    page: TablePage, onEdit: @escaping (RowEdit, Int) -> Void,
    onSelect: @escaping ([Item], Int) -> Void, onSort: @escaping (String, Bool) -> Void,
    onCopy: @escaping () -> Void, onPaste: @escaping () -> Void,
    onUndo: (() -> Void)? = nil, onRedo: (() -> Void)? = nil, editable: Bool = true
  ) {
    self.page = page
    self.onEdit = onEdit
    self.onSelect = onSelect
    self.onSort = onSort
    self.onCopy = onCopy
    self.onPaste = onPaste
    self.onUndo = onUndo
    self.onRedo = onRedo
    self.editable = editable
  }
  public func makeCoordinator() -> Coordinator { Coordinator(self) }
  public func makeNSView(context: Context) -> NSScrollView {
    let table = GridTable()
    table.delegate = context.coordinator
    table.dataSource = context.coordinator
    table.rowHeight = ReadingStyle.points(30, scale: textScale)
    // Empty space must not resemble additional records in a full-height table.
    table.usesAlternatingRowBackgroundColors = false
    table.allowsMultipleSelection = true
    // Copy, paste and the active column all count in the table's own column order.
    table.allowsColumnReordering = false
    table.columnAutoresizingStyle = .noColumnAutoresizing
    table.headerView = NSTableHeaderView()
    table.gridStyleMask = [.solidHorizontalGridLineMask]
    table.setAccessibilityLabel("Working table")
    table.setAccessibilityHelp(
      "Select rows with Shift or Command. Command-C copies selected rows on this page. Left and Right choose a column. Return edits that cell. Tab and Shift-Tab visit editable cells. Paste starts in the active column shown below the table."
    )
    let scroll = NSScrollView()
    scroll.hasVerticalScroller = true
    scroll.hasHorizontalScroller = true
    scroll.documentView = table
    return scroll
  }
  public func updateNSView(_ scroll: NSScrollView, context: Context) {
    guard let table = scroll.documentView as? GridTable else { return }
    update(table, coordinator: context.coordinator)
  }
  func update(_ table: GridTable, coordinator: Coordinator) {
    let selectedIDs = Set(
      table.selectedRowIndexes.compactMap { index in
        coordinator.parent.page.rows.indices.contains(index)
          ? coordinator.parent.page.rows[index].logicalID : nil
      })
    let activeColumnID =
      table.tableColumns.indices.contains(table.activeColumn)
      ? table.tableColumns[table.activeColumn].identifier.rawValue : nil
    let columns = page.dataset.columns
    let columnsChanged = coordinator.columns != columns
    let rowsChanged = coordinator.rowIDs != page.rows.map(\.id)
    let changed =
      columnsChanged || rowsChanged || coordinator.revision != page.revision
      || coordinator.parent.editable != editable || coordinator.textScale != textScale
    // A cell open in the editor. A reload would close it and lose what was typed.
    let editing: (cell: BoundTableCell, editor: NSTextView)? = {
      guard let editor = table.window?.firstResponder as? NSTextView, editor.isFieldEditor,
        // The field editor's delegate is the cell. Its declared type is a protocol the cell
        // does not adopt in Swift, so the cast goes through AnyObject to be checked at run time.
        let cell = (editor.delegate as AnyObject?) as? BoundTableCell,
        cell.enclosingScrollView?.documentView === table
      else { return nil }
      return (cell, editor)
    }()
    // The table only locked, as it does while the edit before this one saves: nothing shown
    // changed, so the open editor stays. What is committed meanwhile is held and saved after.
    let lockOnly =
      !columnsChanged && !rowsChanged && coordinator.revision == page.revision
      && coordinator.textScale == textScale && coordinator.parent.editable && !editable
    coordinator.parent = self
    coordinator.textScale = textScale
    table.rowHeight = ReadingStyle.points(30, scale: textScale)
    table.copyAction = onCopy
    table.pasteAction = onPaste
    table.undoAction = onUndo
    table.redoAction = onRedo
    table.selectionAction = { [weak coordinator, weak table] in
      guard let coordinator, let table else { return }
      coordinator.publishSelection(table)
    }
    guard changed else { return }
    if lockOnly, editing != nil { return }
    var open = coordinator.pendingEditor
    if let editing {
      let typed = editing.editor.string
      open = .init(
        rowID: editing.cell.row.logicalID, column: editing.cell.column,
        text: typed == editing.cell.originalValue ? nil : typed,
        selection: editing.editor.selectedRange())
      // The reload ends this editor. Its text moves to the new cell, not into a save bound to
      // the old revision.
      editing.cell.submissionSent = true
    }
    coordinator.updating = true
    defer { coordinator.updating = false }
    if columnsChanged {
      for column in table.tableColumns { table.removeTableColumn(column) }
      for c in columns {
        let column = NSTableColumn(identifier: .init(c.id))
        column.title = c.title
        column.headerToolTip = c.title
        column.isEditable = editable && c.formula == nil && !page.dataset.archived
        column.width = 160
        column.minWidth = 80
        if c.formula == nil {
          column.sortDescriptorPrototype = NSSortDescriptor(key: c.id, ascending: true)
        }
        table.addTableColumn(column)
      }
      table.activeColumn = columns.firstIndex { $0.id == activeColumnID } ?? 0
      coordinator.columns = columns
    }
    table.headerView?.frame.size.height = ReadingStyle.points(24, scale: textScale)
    for (index, column) in table.tableColumns.enumerated() {
      column.headerCell.font = .systemFont(ofSize: ReadingStyle.points(11, scale: textScale))
      column.isEditable = editable && columns[index].formula == nil && !page.dataset.archived
    }
    table.rowIdentities = page.rows.map(\.logicalID)
    if !table.rowIdentities.contains(table.activeRowID ?? "") { table.activeRowID = nil }
    coordinator.rowIDs = page.rows.map(\.id)
    coordinator.revision = page.revision
    table.reloadData()
    let selected = IndexSet(
      page.rows.indices.filter { selectedIDs.contains(page.rows[$0].logicalID) })
    table.selectRowIndexes(selected, byExtendingSelection: false)
    // NSViewRepresentable updates must not synchronously publish SwiftUI state.
    if !selectedIDs.isEmpty { coordinator.publishSelection(table, deferred: true) }
    coordinator.pendingEditor = nil
    guard editable, !page.dataset.archived else {
      coordinator.pendingEditor = open
      return
    }
    // One held commit a turn: saving it locks the table again, and the next follows it.
    if !coordinator.heldCommits.isEmpty {
      let held = coordinator.heldCommits.removeFirst()
      if let index = page.rows.firstIndex(where: { $0.logicalID == held.rowID }),
        page.values.indices.contains(index),
        (page.values[index][held.column]?.text ?? "") == held.original
      {
        var values = page.rows[index].data.object
        values[held.column] = held.text.isEmpty ? .null : .string(held.text)
        let edit = RowEdit(id: page.rows[index].id, values: values)
        let submit = onEdit
        let revision = page.revision
        DispatchQueue.main.async { submit(edit, revision) }
      }
    }
    guard let open else { return }
    DispatchQueue.main.async { [weak table] in
      // Only when the person is still in the table: focus that moved elsewhere stays there.
      guard let table, let window = table.window,
        window.firstResponder === table || window.firstResponder === window,
        let row = table.rowIdentities.firstIndex(of: open.rowID),
        let column = table.tableColumns.firstIndex(where: { $0.identifier.rawValue == open.column })
      else { return }
      table.focusCell(row: row, column: column)
      table.beginCellEditing()
      guard let text = open.text, let editor = window.firstResponder as? NSTextView,
        editor.isFieldEditor, (editor.delegate as AnyObject?) is BoundTableCell
      else { return }
      editor.string = text
      let length = (text as NSString).length
      editor.setSelectedRange(NSRange(location: min(open.selection.location, length), length: 0))
    }
  }

  public final class Coordinator: NSObject, NSTableViewDataSource, NSTableViewDelegate,
    NSTextFieldDelegate
  {
    var parent: NativeTable
    var columns: [Column] = []
    var rowIDs: [String] = []
    var revision: Int?
    var textScale = 1.0
    var updating = false
    var selectionGeneration = 0
    /// A cell editor a reload closed, to open again with what was typed.
    struct OpenEditor {
      let rowID: String
      let column: String
      let text: String?
      let selection: NSRange
    }
    /// A cell value committed while the table was locked, to save once it is editable.
    struct HeldCommit {
      let rowID: String
      let column: String
      let original: String
      let text: String
    }
    var pendingEditor: OpenEditor?
    var heldCommits: [HeldCommit] = []
    /// The row version whose cell is open in the editor, and the height that shows its text.
    var expandedRowID: String?
    var expandedHeight: CGFloat = 0
    var baseRowHeight: CGFloat { ReadingStyle.points(30, scale: textScale) }
    init(_ parent: NativeTable) { self.parent = parent }
    public func numberOfRows(in tableView: NSTableView) -> Int { parent.page.rows.count }
    public func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
      GridRowView()
    }
    public func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
      guard let expandedRowID, parent.page.rows.indices.contains(row),
        parent.page.rows[row].id == expandedRowID
      else { return baseRowHeight }
      return max(baseRowHeight, expandedHeight)
    }
    /// An open cell grows its row downward so the whole value is visible while it is read or edited.
    func fitExpandedRow(_ cell: BoundTableCell) {
      guard let table = cell.enclosingScrollView?.documentView as? NSTableView,
        let row = parent.page.rows.firstIndex(where: { $0.id == cell.row.id })
      else { return }
      let text = cell.currentEditor()?.string ?? cell.stringValue
      let height = cell.expandedHeight(for: text, minimum: baseRowHeight)
      guard expandedRowID != cell.row.id || abs(expandedHeight - height) > 0.5 else { return }
      expandedRowID = cell.row.id
      expandedHeight = height
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0
        table.noteHeightOfRows(withIndexesChanged: IndexSet(integer: row))
      }
      table.scrollRowToVisible(row)
    }
    func collapseExpandedRow(_ cell: BoundTableCell) {
      guard expandedRowID == cell.row.id else { return }
      expandedRowID = nil
      guard let table = cell.enclosingScrollView?.documentView as? NSTableView,
        let row = parent.page.rows.firstIndex(where: { $0.id == cell.row.id })
      else { return }
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0
        table.noteHeightOfRows(withIndexesChanged: IndexSet(integer: row))
      }
    }
    public func controlTextDidChange(_ notification: Notification) {
      guard let cell = notification.object as? BoundTableCell else { return }
      fitExpandedRow(cell)
    }
    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int)
      -> NSView?
    {
      guard let column = tableColumn,
        let c = parent.page.dataset.columns.first(where: { $0.id == column.identifier.rawValue }),
        parent.page.rows.indices.contains(row), parent.page.values.indices.contains(row)
      else { return nil }
      let value = parent.page.values[row][c.id]?.text ?? ""
      let formula = parent.page.formulas[parent.page.rows[row].logicalID]?[c.id]
      let recalculates = formula != nil && formula?.reason == nil
      let cell = BoundTableCell(
        row: parent.page.rows[row], column: c.id,
        revision: parent.page.revision, value: value)
      cell.focusChanged = { [weak self, weak tableView, weak cell] in
        guard let self, !self.updating, let table = tableView as? GridTable, let cell,
          let current = self.parent.page.rows.firstIndex(where: { $0.id == cell.row.id }),
          self.parent.page.revision == cell.revision,
          let column = self.parent.page.dataset.columns.firstIndex(where: { $0.id == cell.column })
        else { return }
        table.focusCell(row: current, column: column)
      }
      cell.openChanged = { [weak self, weak cell] open in
        guard let self, let cell else { return }
        if open { self.fitExpandedRow(cell) } else { self.collapseExpandedRow(cell) }
      }
      cell.isBordered = false
      cell.backgroundColor = .clear
      cell.font = .systemFont(ofSize: ReadingStyle.points(13, scale: textScale))
      cell.isEditable =
        parent.editable && c.formula == nil && !parent.page.dataset.archived && !recalculates
      cell.isSelectable = true
      cell.delegate = self
      cell.identifier = .init(c.id)
      cell.stringValue = value
      cell.setAccessibilityLabel(
        c.title + (c.unit.map { " (" + $0 + ")" } ?? "") + ", row \(parent.page.offset+row+1)"
          + (c.formula == nil ? "" : ": " + cell.stringValue))
      cell.setAccessibilityElement(true)
      if c.formula != nil {
        cell.setAccessibilityRole(.staticText)
        cell.setAccessibilityValue(cell.stringValue)
        cell.setAccessibilityHelp("Calculated from " + (c.formula ?? ""))
      } else if recalculates, let formula {
        cell.setAccessibilityRole(.staticText)
        cell.setAccessibilityValue(cell.stringValue)
        cell.setAccessibilityHelp("Calculated from =" + formula.formula)
        cell.toolTip = "=" + formula.formula
      } else if let reason = formula?.reason {
        // A saved value reads quieter than a current one, wherever it appears.
        cell.textColor = .secondaryLabelColor
        cell.setAccessibilityRole(.textField)
        cell.setAccessibilityHelp("Saved by Excel, not recalculated. " + reason)
        cell.toolTip = "Saved by Excel, not recalculated. " + reason
      } else {
        cell.setAccessibilityRole(.textField)
        cell.setAccessibilityHelp(
          parent.page.dataset.archived
            ? "Archived table, read only"
            : parent.editable
              ? "Double-click or press Return to edit"
              : "Read only while the table updates or another task runs")
      }
      return GridCellView(field: cell)
    }
    public func controlTextDidBeginEditing(_ notification: Notification) {
      guard let cell = notification.object as? BoundTableCell,
        let c = parent.page.dataset.columns.firstIndex(where: { $0.id == cell.column })
      else { return }
      guard let table = cell.enclosingScrollView?.documentView as? GridTable,
        let row = parent.page.rows.firstIndex(where: { $0.id == cell.row.id }),
        parent.page.revision == cell.revision
      else { return }
      table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
      table.focusCell(row: row, column: c)
    }
    public func control(
      _ control: NSControl, textView: NSTextView, doCommandBy command: Selector
    ) -> Bool {
      guard
        command == #selector(NSResponder.insertTab(_:))
          || command == #selector(NSResponder.insertBacktab(_:)),
        let cell = control as? BoundTableCell,
        let table = cell.enclosingScrollView?.documentView as? GridTable
      else { return false }
      let backwards = command == #selector(NSResponder.insertBacktab(_:))
      guard table.window?.makeFirstResponder(table) == true else { return true }
      if !table.moveCell(backwards ? -1 : 1, editableOnly: true) {
        if backwards {
          table.window?.selectPreviousKeyView(table)
        } else {
          table.window?.selectNextKeyView(table)
        }
      }
      return true
    }
    public func controlTextDidEndEditing(_ notification: Notification) {
      guard let cell = notification.object as? BoundTableCell else { return }
      cell.close()
      if notification.userInfo?["NSTextMovement"] as? Int == NSTextMovement.cancel.rawValue {
        cell.stringValue = cell.originalValue
        return
      }
      guard !cell.submissionSent, cell.stringValue != cell.originalValue else { return }
      cell.submissionSent = true
      // Committed while another save or a page load holds the table: it waits its turn
      // rather than being refused or dropped.
      if !parent.editable {
        heldCommits.append(
          .init(
            rowID: cell.row.logicalID, column: cell.column, original: cell.originalValue,
            text: cell.stringValue))
        return
      }
      // Keep the version and revision that the user actually edited. A refresh
      // never redirects an edit to the row that now occupies the same screen slot.
      var values = cell.row.data.object
      values[cell.column] = cell.stringValue.isEmpty ? .null : .string(cell.stringValue)
      let edit = RowEdit(id: cell.row.id, values: values)
      let submit = parent.onEdit
      let revision = cell.revision
      if updating {
        Task { @MainActor in submit(edit, revision) }
      } else {
        submit(edit, revision)
      }
    }
    func publishSelection(_ table: GridTable, deferred: Bool = false) {
      guard !updating || deferred else { return }
      table.needsDisplay = true
      selectionGeneration += 1
      let generation = selectionGeneration
      let selected = table.selectedRowIndexes.compactMap { index in
        parent.page.rows.indices.contains(index) ? parent.page.rows[index] : nil
      }
      let column = table.activeColumn
      let revision = parent.page.revision
      let rowIDs = parent.page.rows.map(\.id)
      if deferred {
        Task { @MainActor [weak self] in
          guard let self, self.selectionGeneration == generation,
            self.parent.page.revision == revision, self.parent.page.rows.map(\.id) == rowIDs
          else { return }
          self.parent.onSelect(selected, column)
        }
      } else {
        parent.onSelect(selected, column)
      }
    }
    public func tableViewSelectionDidChange(_ notification: Notification) {
      guard !updating, let table = notification.object as? GridTable else { return }
      publishSelection(table)
    }
    public func tableView(
      _ tableView: NSTableView,
      sortDescriptorsDidChange oldDescriptors: [NSSortDescriptor]
    ) {
      guard !updating else { return }
      if let sort = tableView.sortDescriptors.first, let key = sort.key {
        parent.onSort(key, !sort.ascending)
      }
    }
  }
}

/// AppKit may deliver an editing notification after a reload. Retain the
/// immutable binding on the field itself, independently of the current page.
final class BoundTableCell: NSTextField {
  let row: Item
  let column: String
  let revision: Int
  let originalValue: String
  var submissionSent = false
  var focusChanged: (() -> Void)?
  /// Called when the cell opens for reading or editing and when it closes again.
  var openChanged: ((Bool) -> Void)?
  private(set) var isOpen = false
  override func becomeFirstResponder() -> Bool {
    // The field editor copies these settings when it starts, so set them first.
    showWholeText(true)
    let accepted = super.becomeFirstResponder()
    if accepted {
      isOpen = true
      (superview as? GridCellView)?.isOpen = true
      focusChanged?()
      openChanged?(true)
    } else {
      showWholeText(false)
    }
    return accepted
  }
  override func textDidEndEditing(_ notification: Notification) {
    super.textDidEndEditing(notification)
    close()
  }
  /// Returns the cell to one truncated line. Safe to call more than once.
  func close() {
    guard isOpen else { return }
    isOpen = false
    showWholeText(false)
    (superview as? GridCellView)?.isOpen = false
    openChanged?(false)
  }
  /// Closed cells show one line ending in an ellipsis; open cells wrap every line of the value.
  private func showWholeText(_ whole: Bool) {
    usesSingleLineMode = !whole
    cell?.wraps = whole
    cell?.isScrollable = !whole
    lineBreakMode = whole ? .byWordWrapping : .byTruncatingTail
    cell?.truncatesLastVisibleLine = !whole
  }
  /// The row height that shows `text` wrapped at this cell's width, up to twelve lines.
  func expandedHeight(for text: String, minimum: CGFloat) -> CGFloat {
    let font = font ?? .systemFont(ofSize: NSFont.systemFontSize)
    let width = max(20, (superview?.bounds.width ?? bounds.width) - GridCellView.inset * 2 - 4)
    let line = NSLayoutManager().defaultLineHeight(for: font)
    let measured = (text.isEmpty ? " " : text as NSString).boundingRect(
      with: NSSize(width: width, height: .greatestFiniteMagnitude),
      options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: font]
    ).height
    let lines = min(max(1, (measured / line).rounded(.up)), 12)
    return max(minimum, ceil(lines * line) + GridCellView.verticalPadding * 2)
  }
  override func setAccessibilityFocused(_ focused: Bool) {
    super.setAccessibilityFocused(focused)
    if focused { focusChanged?() }
  }
  init(row: Item, column: String, revision: Int, value: String) {
    self.row = row
    self.column = column
    self.revision = revision
    self.originalValue = value
    super.init(frame: .zero)
    // Hovering a cut-off value shows all of it, the way Finder and Numbers do.
    allowsExpansionToolTips = true
    showWholeText(false)
  }
  required init?(coder: NSCoder) { fatalError("Bound cells are created from a table snapshot.") }
}

/// Holds one grid cell. Closed, it centers a single line; open, it fills the cell with an
/// opaque editor surface and an accent outline so text keeps full contrast on any row.
final class GridCellView: NSTableCellView {
  /// Open text sits inside the editor outline; closed text lines up with the column header.
  static let inset: CGFloat = 5
  static let verticalPadding: CGFloat = 6
  private var centered: [NSLayoutConstraint] = []
  private var filled: [NSLayoutConstraint] = []
  private var leading: NSLayoutConstraint!, trailing: NSLayoutConstraint!
  var isOpen = false {
    didSet {
      guard isOpen != oldValue else { return }
      NSLayoutConstraint.deactivate(isOpen ? centered : filled)
      NSLayoutConstraint.activate(isOpen ? filled : centered)
      leading.constant = isOpen ? Self.inset : 0
      trailing.constant = isOpen ? -Self.inset : 0
      needsDisplay = true
    }
  }
  init(field: BoundTableCell) {
    super.init(frame: .zero)
    field.translatesAutoresizingMaskIntoConstraints = false
    field.focusRingType = .none
    addSubview(field)
    textField = field
    leading = field.leadingAnchor.constraint(equalTo: leadingAnchor)
    trailing = field.trailingAnchor.constraint(equalTo: trailingAnchor)
    NSLayoutConstraint.activate([leading, trailing])
    centered = [field.centerYAnchor.constraint(equalTo: centerYAnchor)]
    filled = [
      field.topAnchor.constraint(equalTo: topAnchor, constant: Self.verticalPadding),
      field.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Self.verticalPadding),
    ]
    NSLayoutConstraint.activate(centered)
  }
  required init?(coder: NSCoder) { fatalError("Grid cells are created from a table snapshot.") }
  /// Selected rows use a light tint, so cell text keeps its normal colors.
  override var backgroundStyle: NSView.BackgroundStyle {
    get { .normal }
    set { super.backgroundStyle = .normal }
  }
  override func draw(_ dirtyRect: NSRect) {
    guard isOpen else { return }
    let editable = textField?.isEditable == true
    let box = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 4, yRadius: 4)
    NSColor.textBackgroundColor.setFill()
    box.fill()
    (editable ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
    box.lineWidth = 2
    box.stroke()
  }
}

/// A selected row is tinted with the accent color instead of filled with it. Text stays in
/// its normal colors, and an open editor never sits on a saturated background.
final class GridRowView: NSTableRowView {
  override var interiorBackgroundStyle: NSView.BackgroundStyle { .normal }
  override func drawSelection(in dirtyRect: NSRect) {
    guard selectionHighlightStyle != .none else { return }
    let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    let tint =
      isEmphasized
      ? NSColor.controlAccentColor.withAlphaComponent(dark ? 0.28 : 0.16)
      : NSColor.unemphasizedSelectedContentBackgroundColor
    tint.setFill()
    bounds.fill()
  }
}
