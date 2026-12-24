import SwiftUI

/// The board colors to choose from. Marks and pieces stay the same, so every
/// choice keeps the same contrast between them.
enum BoardStyle: String, CaseIterable, Identifiable, Sendable {
    case heather, walnut, fern, harbor, stone

    var id: Self { self }

    var title: String {
        switch self {
        case .heather: String(localized: "Heather")
        case .walnut: String(localized: "Walnut")
        case .fern: String(localized: "Fern")
        case .harbor: String(localized: "Harbor")
        case .stone: String(localized: "Stone")
        }
    }

    var lightSquare: Color {
        switch self {
        case .heather: Color(light: 0xE8E2EC, dark: 0xCFC6D8)
        case .walnut: Color(light: 0xF0E2CF, dark: 0xD8C7B0)
        case .fern: Color(light: 0xE4EBDC, dark: 0xC9D3BE)
        case .harbor: Color(light: 0xDFE9F0, dark: 0xC2D0DA)
        case .stone: Color(light: 0xE9E8E4, dark: 0xCCCAC5)
        }
    }

    var darkSquare: Color {
        switch self {
        case .heather: Color(light: 0x85779C, dark: 0x75678C)
        case .walnut: Color(light: 0xA5795A, dark: 0x8F6749)
        case .fern: Color(light: 0x6F8C68, dark: 0x5E7A58)
        case .harbor: Color(light: 0x5F87A3, dark: 0x507489)
        case .stone: Color(light: 0x87857F, dark: 0x73716C)
        }
    }
}
