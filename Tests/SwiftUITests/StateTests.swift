import XCTest
@testable import SwiftUI

final class StateTests: XCTestCase {
  private final class Backend: _ViewBackend {
    var redraw: () -> Void = {}
    func begin(_ element: _ViewElement, _ fiber: FiberNode) -> Bool { true }
    func end(_ element: _ViewElement, _ fiber: FiberNode) {}
    func remove(_ fibers: [FiberNode]) {}
  }

  func testStatePersistsAcrossViewRecreation() {
    let fiber = FiberNode()
    var redraws = 0

    let first = State(
      wrappedValue: 0,
      fileID: "StateTests",
      line: 1,
      column: 1
    )
    withStateContext(fiber: fiber, redraw: { redraws += 1 }) {
      XCTAssertEqual(first.wrappedValue, 0)
      first.wrappedValue = 42
    }

    let second = State(
      wrappedValue: 0,
      fileID: "StateTests",
      line: 1,
      column: 1
    )
    withStateContext(fiber: fiber, redraw: { redraws += 1 }) {
      XCTAssertEqual(second.wrappedValue, 42)
    }

    XCTAssertEqual(redraws, 1)
  }

  func testStateDeclarationsUseIndependentSlots() {
    let fiber = FiberNode()
    let first = State(wrappedValue: 1, fileID: "StateTests", line: 2, column: 1)
    let second = State(wrappedValue: 2, fileID: "StateTests", line: 3, column: 1)

    withStateContext(fiber: fiber, redraw: {}) {
      first.wrappedValue = 10
      second.wrappedValue = 20
    }

    XCTAssertEqual(first.wrappedValue, 10)
    XCTAssertEqual(second.wrappedValue, 20)
    XCTAssertEqual(fiber.stateSlots.count, 2)
  }

  func testAppearanceFollowsFiberLifetime() {
    let root = FiberNode()
    let backend = Backend()
    var appeared = 0
    var disappeared = 0

    for _ in 0..<2 {
      var context = _ViewContext(backend: backend, root: root)
      context.visit(
        Text("Visible")
          .onAppear { appeared += 1 }
          .onDisappear { disappeared += 1 }
      )
      context.finish()
    }

    XCTAssertEqual(appeared, 1)
    XCTAssertEqual(disappeared, 0)

    var context = _ViewContext(backend: backend, root: root)
    context.visit(EmptyView())
    context.finish()
    XCTAssertEqual(disappeared, 1)
  }
}
