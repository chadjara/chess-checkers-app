import GameCore
import SwiftUI

/// Where each square sits on screen for a given board size and direction.
struct BoardGeometry {
    let square: CGFloat
    let bottomSide: Side

    func point(column: Int, row: Int) -> BoardPoint {
        bottomSide == .first
            ? BoardPoint(file: column, rank: 7 - row)
            : BoardPoint(file: 7 - column, rank: row)
    }

    func center(of point: BoardPoint) -> CGPoint {
        let column = bottomSide == .first ? point.file : 7 - point.file
        let row = bottomSide == .first ? 7 - point.rank : point.rank
        return CGPoint(x: (CGFloat(column) + 0.5) * square, y: (CGFloat(row) + 0.5) * square)
    }

    func point(at location: CGPoint) -> BoardPoint? {
        guard square > 0, location.x >= 0, location.y >= 0 else { return nil }
        let column = Int(location.x / square)
        let row = Int(location.y / square)
        guard column < 8, row < 8 else { return nil }
        return point(column: column, row: row)
    }
}

/// The board for either game, with tap-to-move and drag-and-drop.
struct BoardView<Position: GamePosition>: View {
    let board: BoardModel<Position>

    @Environment(\.theme) private var theme
    @Environment(AppSettings.self) private var settings

    private struct Drag {
        var pieceID: TrackedPiece.ID
        var location: CGPoint
    }

    @State private var drag: Drag?
    /// True once a touch has become a drag, even one that picked up nothing.
    @State private var hasDragged = false
    @GestureState private var isTouching = false

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let geometry = BoardGeometry(square: size / 8, bottomSide: board.bottomSide)
            ZStack {
                BoardSurface(skin: theme.board.skin).equatable()
                squares(geometry)
                pieces(geometry)
                if let arrow = board.arrow {
                    MoveArrow(points: arrow.points.map(geometry.center), square: geometry.square)
                        .transition(.opacity)
                }
                if !board.choices.isEmpty {
                    PromotionPicker(board: board, square: geometry.square)
                }
            }
            .frame(width: size, height: size)
            .contentShape(Rectangle())
            .gesture(touch(geometry))
        }
        .aspectRatio(1, contentMode: .fit)
        .overlay(alignment: .bottom) { PictureCheck().offset(y: 230) }
        .onChange(of: isTouching) { _, isTouching in
            // The system can cancel a touch without ending it.
            if !isTouching { endDrag() }
        }
    }

    private func squares(_ geometry: BoardGeometry) -> some View {
        let targets = settings.showsLegalMoves ? board.targets : []
        let jumpers = board.selection.isEmpty ? board.jumpers : []
        let lastMove = Set(board.lastMove?.points ?? [])
        let layout = board.position.layout
        let checkedKing = board.position.checkedKing
        return ForEach(0..<64, id: \.self) { index in
            let point = geometry.point(column: index % 8, row: index / 8)
            SquareView(
                kind: board.kind,
                name: Position.name(of: point),
                // Chess labels only the edges. Checkers numbers each playable
                // square, because its moves are written with those numbers.
                rankLabel: board.kind == .chess && index % 8 == 0 ? "\(point.rank + 1)" : nil,
                fileLabel: board.kind == .chess && index / 8 == 7
                    ? Position.name(of: point).map { String($0.prefix(1)) } : nil,
                isDark: (point.file + point.rank).isMultiple(of: 2),
                piece: layout[point],
                marks: SquareView.Marks(
                    isSelected: board.selection.path.last == point,
                    isTarget: targets.contains(point),
                    isLastMove: lastMove.contains(point),
                    isInCheck: checkedKing == point,
                    mustJump: jumpers.contains(point),
                    isSpotlit: board.spotlight == point
                )
            )
            .accessibilityAction { board.tap(point) }
            .frame(width: geometry.square, height: geometry.square)
            .position(geometry.center(of: point))
        }
    }

    private func pieces(_ geometry: BoardGeometry) -> some View {
        ForEach(board.tracker.pieces) { tracked in
            let isDragged = drag?.pieceID == tracked.id
            PieceView(piece: tracked.piece)
                .frame(width: geometry.square, height: geometry.square)
                .scaleEffect(isDragged ? 1.35 : 1)
                .shadow(color: .black.opacity(isDragged ? 0.35 : 0), radius: 6, y: 4)
                .position(isDragged ? drag!.location : geometry.center(of: tracked.point))
                .zIndex(isDragged ? 2 : tracked.id == board.movingPiece ? 1 : 0)
                .transition(.opacity)
        }
        .allowsHitTesting(false)
    }

    /// One gesture for both ways to move, so a tap never waits for a drag to fail.
    private func touch(_ geometry: BoardGeometry) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isTouching) { _, isTouching, _ in isTouching = true }
            .onChanged { value in
                let distance = hypot(value.translation.width, value.translation.height)
                if !hasDragged, distance > 8 {
                    hasDragged = true
                    if let point = geometry.point(at: value.startLocation),
                       board.beginDrag(at: point),
                       let piece = board.tracker.piece(at: point) {
                        drag = Drag(pieceID: piece.id, location: value.location)
                    }
                }
                drag?.location = value.location
            }
            .onEnded { value in
                let point = geometry.point(at: value.location)
                if hasDragged {
                    if drag != nil, let point { board.drop(at: point) }
                } else if let point {
                    board.tap(point)
                }
                endDrag()
            }
    }

    private func endDrag() {
        hasDragged = false
        guard drag != nil else { return }
        withCalmAnimation(.snappy(duration: 0.28)) { drag = nil }
    }
}

/// The marks and labels on one square. The marks differ in shape as well as color.
struct SquareView: View {
    struct Marks: Equatable {
        var isSelected = false
        var isTarget = false
        var isLastMove = false
        var isInCheck = false
        var mustJump = false
        var isSpotlit = false
    }

    let kind: GameKind
    /// Nil for squares that checkers does not use.
    let name: String?
    let rankLabel: String?
    let fileLabel: String?
    let isDark: Bool
    let piece: BoardPiece?
    let marks: Marks

    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size.width
            let board = theme.board
            ZStack {
                Color.clear
                if marks.isLastMove {
                    Rectangle().fill(board.highlight.opacity(0.42))
                }
                if marks.isInCheck {
                    Rectangle().strokeBorder(
                        board.check, style: StrokeStyle(lineWidth: size * 0.09, dash: [size * 0.16, size * 0.08])
                    )
                }
                if marks.mustJump {
                    Circle()
                        .strokeBorder(board.highlight, lineWidth: size * 0.05)
                        .padding(size * 0.02)
                }
                if marks.isSelected {
                    Rectangle().strokeBorder(board.highlight, lineWidth: size * 0.08)
                    Rectangle().strokeBorder(board.highlightEdge, lineWidth: size * 0.02)
                }
                if marks.isSpotlit {
                    Rectangle().fill(board.highlight)
                    Rectangle().strokeBorder(board.highlightEdge, lineWidth: size * 0.05)
                }
                if marks.isTarget { target(size) }
                if let rankLabel { label(rankLabel, size: size, alignment: .topLeading) }
                if let fileLabel { label(fileLabel, size: size, alignment: .bottomTrailing) }
                if kind == .checkers, piece == nil, let name {
                    label(name, size: size, alignment: .topLeading)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("square-\(name ?? "unused")")
        .accessibilityHidden(name == nil)
    }

    /// A dot on an empty square, or a ring around a piece that can be taken.
    @ViewBuilder
    private func target(_ size: CGFloat) -> some View {
        if piece == nil {
            Circle()
                .fill(theme.board.highlight)
                .stroke(theme.board.highlightEdge, lineWidth: size * 0.03)
                .frame(width: size * 0.3)
        } else {
            Circle()
                .stroke(theme.board.highlightEdge, lineWidth: size * 0.12)
                .stroke(theme.board.highlight, lineWidth: size * 0.07)
                .padding(size * 0.06)
        }
    }

    private func label(_ text: String, size: CGFloat, alignment: Alignment) -> some View {
        Text(text)
            .font(.system(size: size * 0.17, weight: .semibold))
            .foregroundStyle(isDark ? theme.board.darkSquareLabel : theme.board.lightSquareLabel)
            .padding(size * 0.05)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
    }

    private var accessibilityLabel: String {
        guard let name else { return "" }
        guard let piece else { return String(localized: "\(name), empty") }
        return "\(name), \(kind.describe(piece))"
    }

    private var accessibilityValue: String {
        var values: [String] = []
        if marks.isSelected { values.append(String(localized: "Selected")) }
        if marks.isTarget { values.append(String(localized: "Can move here")) }
        if marks.mustJump { values.append(String(localized: "Can jump")) }
        if marks.isSpotlit { values.append(String(localized: "Highlighted")) }
        if marks.isInCheck { values.append(String(localized: "In check")) }
        return values.joined(separator: ", ")
    }
}

/// Points out a move, with one arrowhead at the end of its path.
struct MoveArrow: View {
    let points: [CGPoint]
    let square: CGFloat

    @Environment(\.theme) private var theme

    var body: some View {
        ZStack {
            path.stroke(theme.board.highlightEdge, style: stroke(square * 0.2))
            head(square * 0.42).fill(theme.board.highlightEdge)
            path.stroke(theme.board.highlight, style: stroke(square * 0.13))
            head(square * 0.33).fill(theme.board.highlight)
        }
        .opacity(0.92)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    /// The direction of the last step, as a unit vector.
    private var direction: CGVector {
        let from = points[points.count - 2]
        let to = points[points.count - 1]
        let length = max(hypot(to.x - from.x, to.y - from.y), 1)
        return CGVector(dx: (to.x - from.x) / length, dy: (to.y - from.y) / length)
    }

    private var path: Path {
        Path { path in
            var line = points
            // Stop short, so the line ends inside the arrowhead.
            line[line.count - 1].x -= direction.dx * square * 0.3
            line[line.count - 1].y -= direction.dy * square * 0.3
            path.addLines(line)
        }
    }

    private func head(_ size: CGFloat) -> Path {
        let tip = points[points.count - 1]
        let d = direction
        // Both heads share a center, so the larger one outlines the smaller.
        let center = CGPoint(x: tip.x - d.dx * square * 0.16, y: tip.y - d.dy * square * 0.16)
        return Path { path in
            path.move(to: CGPoint(x: center.x + d.dx * size * 0.75, y: center.y + d.dy * size * 0.75))
            for side in [1.0, -1.0] {
                path.addLine(to: CGPoint(
                    x: center.x - d.dx * size * 0.5 - d.dy * size * 0.8 * side,
                    y: center.y - d.dy * size * 0.5 + d.dx * size * 0.8 * side))
            }
            path.closeSubpath()
        }
    }
}

/// Asks what a pawn should become.
struct PromotionPicker<Position: GamePosition>: View {
    let board: BoardModel<Position>
    let square: CGFloat

    @Environment(\.theme) private var theme

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .contentShape(Rectangle())
                .onTapGesture { board.cancelChoice() }
                .accessibilityLabel("Cancel")
                .accessibilityAddTraits(.isButton)
            VStack(spacing: square * 0.2) {
                Text("Promote to")
                    .font(.headline)
                HStack(spacing: square * 0.1) {
                    ForEach(board.choices, id: \.self) { move in
                        if let piece = board.position.applying(move).layout[move.points[1]] {
                            Button {
                                board.choose(move)
                            } label: {
                                PieceView(piece: piece)
                                    .frame(width: square * 1.2, height: square * 1.2)
                                    .background(theme.board.darkSquare, in: .rect(cornerRadius: square * 0.2))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(piece.shape.title)
                            .accessibilityIdentifier("promote-\(piece.shape.rawValue)")
                        }
                    }
                }
            }
            .padding(square * 0.3)
            .background(theme.panel, in: .rect(cornerRadius: square * 0.35))
        }
    }
}

private struct PictureCheck: View {
    @State private var text = "check"
    var body: some View {
        Button(text) { text = DrawingCache.shared.report() }.accessibilityIdentifier("picture-check")
    }
}
