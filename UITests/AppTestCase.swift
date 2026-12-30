import XCTest

/// Drives the real interface and takes screenshots.
@MainActor
class AppTestCase: XCTestCase {
    let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        // Show what was on screen when a check failed.
        guard let testRun, testRun.totalFailureCount > 0 else { return }
        try screenshot("failed-" + name.filter { $0.isLetter || $0.isNumber })
    }

    // MARK: Helpers

    /// Launches with only the given saved games, written as slot, start, and moves.
    func launch(chess: (String, [String])? = nil, checkers: (String, [String])? = nil, ranked: [String: Any]? = nil) throws {
        var saves: [String: Any] = [:]
        for (kind, game) in [("chess", chess), ("checkers", checkers)] {
            guard let game else { continue }
            saves["\(kind)-two-player"] = [
                "version": 1, "kind": kind, "start": game.0, "moves": game.1,
            ] as [String: Any]
        }
        if let ranked { saves["chess-ranked"] = ranked }
        let json = try JSONSerialization.data(withJSONObject: saves)
        app.launchEnvironment["TEST_SAVES"] = String(decoding: json, as: UTF8.self)
        app.launch()
    }

    func tap(_ identifier: String) {
        let button = app.buttons[identifier].firstMatch
        if !button.waitForExistence(timeout: 20) {
            // It may be further down the screen.
            app.swipeUp()
        }
        XCTAssertTrue(button.waitForExistence(timeout: 20), "Missing \(identifier)")
        button.tap()
    }

    /// Starts a new game for two players.
    func startTwoPlayers(_ kind: String) {
        tap("new-\(kind)")
        tap("Two players")
        tap("start-game")
    }

    /// Finds the text panel in lessons, puzzles, and hints.
    func expectPanel(_ text: String, line: UInt = #line) {
        let panel = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 60), "Missing text: \(text)", line: line)
    }

    func square(_ name: String) -> XCUIElement { app.buttons["square-\(name)"] }

    func play(_ squares: String...) {
        for name in squares { tap("square-\(name)") }
    }

    /// Plays a move written as in the app's files, such as "e2e4", "a7a8q", or "11x18x25".
    func play(move: String) {
        let (from, to) = squares(of: move)
        play(from, to)
        if move.count == 5, move.hasSuffix("q") { tap("promote-queen") }
    }

    func squares(of move: String) -> (String, String) {
        let parts = move.split { $0 == "-" || $0 == "x" }.map(String.init)
        return parts.count > 1
            ? (parts[0], parts[parts.count - 1]) : (String(move.prefix(2)), String(move.dropFirst(2).prefix(2)))
    }

    /// Reads one of the app's lesson files. The simulator can see the Mac's files.
    func resource<Content: Decodable>(_ name: String, as _: Content.Type) throws -> Content {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Packages/GameCore/Sources/GameCore/Resources/\(name).json")
        return try JSONDecoder().decode(Content.self, from: Data(contentsOf: file))
    }

    func expect(_ name: String, _ content: String, line: UInt = #line) {
        expect(square(name), "label", "\(name), \(content)", line: line)
    }

    func expectStatus(_ text: String, line: UInt = #line) {
        expect(app.staticTexts["status"], "label", text, line: line)
    }

    func expect(_ element: XCUIElement, _ key: String, _ value: String, line: UInt) {
        let matches = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "\(key) == %@", value), object: element)
        // The simulators for tests can take most of a minute to show a new screen.
        let result = XCTWaiter().wait(for: [matches], timeout: 60)
        let found = element.exists ? element.label : "nothing"
        XCTAssertEqual(result, .completed, "Expected \(value), found \(found)", line: line)
    }

    /// Squares of one shade that hold the same thing after 1. e4 d5 2. exd5 Nf6
    /// must look alike. This finds a board or a piece that was only partly drawn.
    func expectEvenBoard(_ name: String, line: UInt = #line) {
        let corners = (square("a8").frame, square("h1").frame)
        guard let first = unevenness(corners), first > 0.05 else { return }
        Thread.sleep(forTimeInterval: 3)
        let later = unevenness(corners) ?? -1
        XCTFail("Uneven board in \(name): \(first), and \(later) after three seconds", line: line)
    }

    /// The largest difference in average color between squares that should match, from 0 to 1.
    private func unevenness(_ corners: (CGRect, CGRect)) -> Double? {
        let groups = [
            "b3 d3 f3 h3 c4 e4 g4 b5 f5 h5 c6 e6 g6", "e3 g3 b4 d4 f4 h4 c5 e5 g5 b6 d6 h6",
            "b2 d2 f2 h2", "c2 g2", "b7 f7 h7", "c7 e7 g7",
        ]
        let picture = XCUIScreen.main.screenshot().image
        guard let screen = picture.cgImage else { return nil }
        let scale = CGFloat(screen.width) / picture.size.width
        let step = CGSize(
            width: (corners.1.minX - corners.0.minX) / 7, height: (corners.1.minY - corners.0.minY) / 7)
        func average(_ name: Substring) -> [Double] {
            let codes = Array(name.utf8)
            let area = CGRect(
                x: corners.0.minX + CGFloat(codes[0] - 97) * step.width,
                y: corners.0.minY + CGFloat(56 - codes[1]) * step.height, width: step.width, height: step.height
            ).insetBy(dx: step.width / 10, dy: step.height / 10)
            let part = CGRect(
                x: area.minX * scale, y: area.minY * scale, width: area.width * scale, height: area.height * scale
            ).integral
            let width = Int(part.width), height = Int(part.height)
            var bytes = [UInt8](repeating: 0, count: width * height * 4)
            bytes.withUnsafeMutableBytes { buffer in
                guard let square = screen.cropping(to: part), let context = CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
                context.draw(square, in: CGRect(x: 0, y: 0, width: width, height: height))
            }
            var sums = [0, 0, 0]
            for index in bytes.indices where index % 4 < 3 { sums[index % 4] += Int(bytes[index]) }
            return sums.map { Double($0) / Double(width * height * 255) }
        }
        let differences = groups.flatMap { group in
            let colors = group.split(separator: " ").map(average)
            return (0..<3).map { part in
                let values = colors.map { $0[part] }
                return (values.max() ?? 0) - (values.min() ?? 0)
            }
        }
        return differences.max()
    }

    func screenshot(_ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        // Let animations finish first.
        Thread.sleep(forTimeInterval: 0.8)
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
        let file = URL(fileURLWithPath: folder).appendingPathComponent("\(device)-\(name).png")
        // Pictures are for people to look at. A slow machine that cannot take one
        // says nothing about the app, so that alone does not fail the test.
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        try XCTExpectFailure("The simulator was too slow to take a picture", options: options) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
        }
    }
}
