// Estes testes validam as decisoes do aplicativo sem depender de camera ou .mlmodel.

import XCTest
@testable import CrassificadorCraques

final class ClassificationTests: XCTestCase {
    func testEmptyPredictionsThrowAnError() {
        XCTAssertThrowsError(try FootballPlayerClassificationService.interpret([])) { error in
            XCTAssertEqual(error as? ClassificationError, .emptyResults)
        }
    }

    func testHighestConfidencePredictionWins() throws {
        let result = try FootballPlayerClassificationService.interpret([
            (identifier: "messi", confidence: 0.40),
            (identifier: "haaland", confidence: 0.91)
        ])

        XCTAssertEqual(result.player, .haaland)
        XCTAssertEqual(result.confidence, 0.91, accuracy: 0.0001)
    }

    func testValueBelowThresholdIsUncertain() {
        let result = ClassificationResult(player: .messi, confidence: 0.6499)
        XCTAssertEqual(
            ClassificationState.decision(for: result, threshold: 0.65),
            .unknown(bestMatch: .messi, confidence: 0.6499)
        )
    }

    func testThresholdValueIsConfident() {
        let result = ClassificationResult(player: .cr7, confidence: 0.65)
        XCTAssertEqual(
            ClassificationState.decision(for: result, threshold: 0.65),
            .result(result)
        )
    }

}
