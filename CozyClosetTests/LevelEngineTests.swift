import XCTest
@testable import CozyCloset

final class LevelEngineTests: XCTestCase {
    private let content = GameContent.shared

    private func item(_ code: String) -> Item { Item(code: code)! }

    /// Small hand-made level: two towels of each color, one empty shelf.
    private func tinyLevel(rules: [String] = []) throws -> Level {
        let json = """
        {"id":99,"clientId":"lee","columns":2,"shelfCount":4,"capacity":2,
         "shelves":[["blush:towel"],["sage:towel"],[],[]],
         "basket":["sage:towel","keepsake","blush:towel"],
         "rules":[\(rules.joined(separator: ","))],"par":2,"keepsakeId":"napkin"}
        """
        return try JSONDecoder().decode(Level.self, from: Data(json.utf8))
    }

    func testContentLoads() {
        XCTAssertEqual(content.levels.count, 15)
        XCTAssertEqual(content.clients.count, 5)
        for level in content.levels {
            XCTAssertNotNil(content.client(forLevel: level.id), "Level \(level.id) has no client")
            XCTAssertEqual(level.shelves.count, level.shelfCount, "Level \(level.id) shelf count")
            if let k = level.keepsakeId { XCTAssertNotNil(content.keepsake(k), "Missing keepsake \(k)") }
            XCTAssertNotEqual(level.basket.last, .keepsake, "Level \(level.id): keepsake must not be the last basket entry")
            // Every item type comes in exactly one full stack.
            var counts: [Item: Int] = [:]
            for stack in level.shelves { for i in stack { counts[i, default: 0] += 1 } }
            for case .item(let i) in level.basket { counts[i, default: 0] += 1 }
            XCTAssertTrue(counts.values.allSatisfy { $0 == level.capacity }, "Level \(level.id) item counts")
        }
        for client in content.clients {
            XCTAssertEqual(client.style.categories.count, 3, "\(client.id) style needs Top, Bottom, Extra")
        }
    }

    /// The generator proves each level is solvable; replay its solution through the Swift rules.
    func testEveryLevelSolutionReplays() throws {
        for level in content.levels {
            var engine = LevelEngine(level: level)
            let solution = try XCTUnwrap(level.solution, "Level \(level.id) has no solution")
            for move in solution {
                if move.from == -1 {
                    var drew = engine.draw()
                    if case .keepsake = drew { drew = engine.draw() }
                    guard case .drew = drew else { return XCTFail("Level \(level.id): draw failed: \(drew)") }
                    XCTAssertTrue(engine.fold())
                } else {
                    XCTAssertEqual(engine.tapShelf(move.from), .picked, "Level \(level.id)")
                }
                XCTAssertEqual(engine.tapShelf(move.to), .placed, "Level \(level.id) move \(move)")
            }
            XCTAssertTrue(engine.isSolved, "Level \(level.id) not solved by its stored solution")
            XCTAssertEqual(engine.moves, solution.count)
            XCTAssertGreaterThanOrEqual(level.par, solution.count)
        }
    }

    func testMustFoldBeforePlacing() throws {
        var e = LevelEngine(level: try tinyLevel())
        XCTAssertEqual(e.draw(), .drew(item("sage:towel")))
        XCTAssertEqual(e.tapShelf(1), .needsFold)
        e.fold()
        XCTAssertEqual(e.tapShelf(0), .mismatch)
        XCTAssertEqual(e.tapShelf(1), .placed)
        XCTAssertEqual(e.moves, 1)
    }

    func testCapacityAndKeepsake() throws {
        var e = LevelEngine(level: try tinyLevel())
        _ = e.draw(); e.fold(); _ = e.tapShelf(1)
        XCTAssertEqual(e.draw(), .keepsake("napkin"))
        XCTAssertTrue(e.keepsakeFound)
        _ = e.draw(); e.fold()
        XCTAssertEqual(e.tapShelf(1), .full)
        XCTAssertEqual(e.tapShelf(0), .placed)
        XCTAssertTrue(e.isSolved)
    }

    func testUndoRestoresAndSkipsFoundKeepsake() throws {
        var e = LevelEngine(level: try tinyLevel())
        _ = e.draw(); e.fold(); _ = e.tapShelf(1)
        _ = e.draw() // keepsake
        XCTAssertTrue(e.undo())
        XCTAssertEqual(e.shelves[1].count, 1)
        XCTAssertEqual(e.moves, 0)
        // The keepsake was already found, so it is not drawn again.
        XCTAssertEqual(e.draw(), .drew(item("sage:towel")))
        XCTAssertTrue(e.undo()) // cancels the held item
        XCTAssertNil(e.hand)
        XCTAssertEqual(e.basketRemaining, 2)
    }

    func testShelfToShelfMoveAndReturn() throws {
        var e = LevelEngine(level: try tinyLevel())
        XCTAssertEqual(e.tapShelf(0), .picked)
        XCTAssertEqual(e.tapShelf(0), .returned)
        XCTAssertEqual(e.moves, 0)
        XCTAssertEqual(e.tapShelf(0), .picked)
        XCTAssertEqual(e.tapShelf(2), .placed)
        XCTAssertEqual(e.shelves[2], [item("blush:towel")])
    }

    func testRowRuleBlocksWin() throws {
        // Rule: towels belong on row 1 (the bottom row).
        let level = try tinyLevel(rules: [#"{"type":"kindRow","kind":"towel","row":1}"#])
        var e = LevelEngine(level: level)
        _ = e.draw(); e.fold(); _ = e.tapShelf(1)
        _ = e.draw(); _ = e.draw(); e.fold(); _ = e.tapShelf(0)
        XCTAssertFalse(e.isSolved, "Towels sit on row 0, rule says row 1")
    }

    func testStuckAndExtraShelf() throws {
        let json = """
        {"id":98,"clientId":"lee","columns":2,"shelfCount":2,"capacity":2,
         "shelves":[["blush:towel"],["sage:towel"]],
         "basket":["butter:towel","blush:towel","sage:towel","butter:towel"],"rules":[],"par":4}
        """
        let level = try JSONDecoder().decode(Level.self, from: Data(json.utf8))
        var e = LevelEngine(level: level)
        _ = e.draw(); e.fold()
        XCTAssertTrue(e.isStuck)
        e.addShelf()
        XCTAssertFalse(e.isStuck)
        XCTAssertEqual(e.tapShelf(2), .placed)
    }

    func testStars() {
        XCTAssertEqual(LevelEngine.stars(moves: 10, par: 10), 3)
        XCTAssertEqual(LevelEngine.stars(moves: 13, par: 10), 2)
        XCTAssertEqual(LevelEngine.stars(moves: 30, par: 10), 1)
    }
}
