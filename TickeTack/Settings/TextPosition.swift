import SwiftUI

/// One of the nine fixed phrase positions inside a display's visible frame (requirement 4.4).
///
/// The raw value is the persisted form.
enum TextPosition: String, CaseIterable, Codable, Sendable {
    case topLeading, top, topTrailing, leading, center, trailing, bottomLeading, bottom, bottomTrailing

    /// The SwiftUI frame alignment that places the phrase at this position.
    var alignment: Alignment {
        switch self {
        case .topLeading: return .topLeading
        case .top: return .top
        case .topTrailing: return .topTrailing
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        case .bottomLeading: return .bottomLeading
        case .bottom: return .bottom
        case .bottomTrailing: return .bottomTrailing
        }
    }

    /// The alignment of wrapped lines, matching the horizontal part of the position.
    var textAlignment: TextAlignment {
        switch self {
        case .topLeading, .leading, .bottomLeading: return .leading
        case .top, .center, .bottom: return .center
        case .topTrailing, .trailing, .bottomTrailing: return .trailing
        }
    }
}
