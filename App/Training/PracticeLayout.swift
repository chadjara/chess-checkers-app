import GameCore
import SwiftUI

/// A board beside or above a panel of text and buttons.
struct PracticeLayout<Position: CoachedPosition, Panel: View>: View {
    let board: BoardModel<Position>
    @ViewBuilder var panel: Panel

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > proxy.size.height
            let layout = isWide
                ? AnyLayout(HStackLayout(spacing: 20)) : AnyLayout(VStackLayout(spacing: 12))
            let panelWidth = min(max(proxy.size.width * 0.34, 260), 420)
            // Tall screens leave room to read, and more of it when the text is large.
            let side = isWide
                ? min(proxy.size.height - 24, proxy.size.width - panelWidth - 44)
                : min(proxy.size.width - 16, proxy.size.height * (typeSize.isAccessibilitySize ? 0.45 : 0.62))
            layout {
                BoardView(board: board)
                    .clipShape(.rect(cornerRadius: 6))
                    .frame(width: max(side, 0), height: max(side, 0))
                    .frame(maxWidth: isWide ? .infinity : nil)
                ScrollView {
                    panel
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(isWide ? 0 : 8)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(width: isWide ? panelWidth : nil)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(isWide ? 12 : 8)
        }
        .background(theme.background)
        .sensoryFeedback(trigger: board.lastMove) { _, new in new == nil ? nil : .impact(weight: .light) }
    }
}

/// A block of lesson text with a small heading.
struct PanelText: View {
    let title: String
    let text: String
    var symbol: String?
    var isWarning = false

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label {
                Text(title)
            } icon: {
                if let symbol {
                    Image(systemName: symbol)
                        .foregroundStyle(isWarning ? theme.board.check : theme.accent)
                }
            }
            .font(.headline)
            Text(text).font(.body)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(theme.panel, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("panel-text")
    }
}

/// Explains a wrong move and offers another try.
struct MistakeView: View {
    let text: String
    let tryAgain: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PanelText(title: String(localized: "Not quite"), text: text, symbol: "xmark.circle.fill", isWarning: true)
            Button("Try again", systemImage: "arrow.uturn.backward", action: tryAgain)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }
}
