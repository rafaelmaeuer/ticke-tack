import Foundation
import Testing

@testable import TickeTack

/// Verifies that the monitor selection keeps a stable display identity through persistence (requirement 3.7).
@Suite struct MonitorSelectionTests {
    @Test(arguments: [
        MonitorSelection.allDisplays,
        .display(id: 4_280_324, name: "LG UltraFine"),
        .display(id: 1, name: ""),
    ])
    func survivesAJSONRoundTrip(selection: MonitorSelection) throws {
        let data = try JSONEncoder().encode(selection)
        #expect(try JSONDecoder().decode(MonitorSelection.self, from: data) == selection)
    }

    @Test func decodesTheDocumentedJSONShapes() throws {
        let all = Data(#"{"allDisplays":{}}"#.utf8)
        let single = Data(#"{"display":{"id":4280324,"name":"LG UltraFine"}}"#.utf8)
        #expect(try JSONDecoder().decode(MonitorSelection.self, from: all) == .allDisplays)
        #expect(
            try JSONDecoder().decode(MonitorSelection.self, from: single)
                == .display(id: 4_280_324, name: "LG UltraFine")
        )
    }

    @Test func distinguishesDisplaysByIdentity() {
        #expect(MonitorSelection.display(id: 1, name: "A") != .display(id: 2, name: "A"))
        #expect(MonitorSelection.display(id: 1, name: "A") != .allDisplays)
    }
}
