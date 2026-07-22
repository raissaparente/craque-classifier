// Estes testes protegem o contrato entre as labels do Create ML e os nomes da UI.

import XCTest
@testable import CrassificadorCraques

final class FootballPlayerTests: XCTestCase {
    func testPlayerDisplayNames() {
        XCTAssertEqual(FootballPlayer(rawValue: "messi")?.displayName, "Lionel Messi")
        XCTAssertEqual(FootballPlayer(rawValue: "cr7")?.displayName, "Cristiano Ronaldo")
        XCTAssertEqual(FootballPlayer(rawValue: "haaland")?.displayName, "Erling Haaland")
        XCTAssertEqual(FootballPlayer(rawValue: "yamal")?.displayName, "Lamine Yamal")
    }

    func testUnknownIdentifierIsRejected() {
        XCTAssertNil(FootballPlayer(rawValue: "neymar"))
        XCTAssertThrowsError(
            try FootballPlayerClassificationService.interpret([
                (identifier: "neymar", confidence: 0.99)
            ])
        ) { error in
            XCTAssertEqual(error as? ClassificationError, .unsupportedIdentifier("neymar"))
        }
    }
}
