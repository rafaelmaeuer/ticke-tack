import SwiftUI

/// A 3×3 grid that picks one of the nine phrase positions (requirements 4.4, 8.7).
///
/// Each cell is a button with a German accessibility label ("oben links" … "unten rechts") and the selected trait;
/// the selected cell shows a filled symbol, so the state is not conveyed by color alone. When the grid has keyboard
/// focus, the arrow keys move the selection. VoiceOver sees one group labelled with the picker's title.
struct PositionPicker: View {
    /// A direction the arrow keys move the selection in.
    enum MoveDirection: Sendable {
        case up, down, left, right
    }

    /// The positions in reading order: one row per vertical placement, leading to trailing.
    static let rows: [[TextPosition]] = [
        [.topLeading, .top, .topTrailing],
        [.leading, .center, .trailing],
        [.bottomLeading, .bottom, .bottomTrailing],
    ]

    private let title: LocalizedStringKey
    @Binding private var selection: TextPosition
    @FocusState private var isFocused: Bool

    /// Creates a picker labelled `title` that reads and writes `selection`.
    init(_ title: LocalizedStringKey, selection: Binding<TextPosition>) {
        self.title = title
        _selection = selection
    }

    /// The German accessibility label of `position`.
    static func label(for position: TextPosition) -> String {
        switch position {
        case .topLeading: return String(localized: "oben links")
        case .top: return String(localized: "oben Mitte")
        case .topTrailing: return String(localized: "oben rechts")
        case .leading: return String(localized: "Mitte links")
        case .center: return String(localized: "Mitte")
        case .trailing: return String(localized: "Mitte rechts")
        case .bottomLeading: return String(localized: "unten links")
        case .bottom: return String(localized: "unten Mitte")
        case .bottomTrailing: return String(localized: "unten rechts")
        }
    }

    /// The neighbour of `position` in `direction`; the selection stays put at the grid edge.
    static func position(from position: TextPosition, moving direction: MoveDirection) -> TextPosition {
        guard let row = rows.firstIndex(where: { $0.contains(position) }),
            let column = rows[row].firstIndex(of: position)
        else {
            return position
        }
        let target: (row: Int, column: Int)
        switch direction {
        case .up: target = (row - 1, column)
        case .down: target = (row + 1, column)
        case .left: target = (row, column - 1)
        case .right: target = (row, column + 1)
        }
        guard rows.indices.contains(target.row), rows[target.row].indices.contains(target.column) else {
            return position
        }
        return rows[target.row][target.column]
    }

    /// The labelled grid.
    var body: some View {
        LabeledContent {
            grid
        } label: {
            Text(title)
        }
    }

    private var grid: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            ForEach(Self.rows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { position in
                        cell(for: position)
                    }
                }
            }
        }
        .padding(4)
        .focusable()
        .focused($isFocused)
        .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
            guard let direction = Self.direction(for: press.key) else { return .ignored }
            selection = Self.position(from: selection, moving: direction)
            return .handled
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(Self.label(for: selection)))
    }

    private func cell(for position: TextPosition) -> some View {
        let isSelected = position == selection
        return Button {
            selection = position
            isFocused = true
        } label: {
            Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                .imageScale(.large)
                .frame(width: 32, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
        .help(Self.label(for: position))
        .accessibilityLabel(Text(Self.label(for: position)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private static func direction(for key: KeyEquivalent) -> MoveDirection? {
        switch key {
        case .upArrow: return .up
        case .downArrow: return .down
        case .leftArrow: return .left
        case .rightArrow: return .right
        default: return nil
        }
    }
}
