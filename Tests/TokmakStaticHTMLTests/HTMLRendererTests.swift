import XCTest
import SwiftUI
import TokmakStaticHTML

final class HTMLRendererTests: XCTestCase {
  func testRendersAndUpdatesState() {
    struct Counter: View {
      @State var count = 0

      var body: some View {
        Button("Count: \(count)") {
          count += 1
        }
      }
    }

    let renderer = HTMLRenderer()
    XCTAssertTrue(renderer.render(Counter()).contains("Count: 0"))
    XCTAssertTrue(renderer.perform(action: 0)?.contains("Count: 1") == true)
  }

  func testRendersAndDismissesSheet() {
    struct SheetHost: View {
      @State var isPresented = false

      var body: some View {
        Button("Show sheet") {
          isPresented = true
        }
        .sheet(isPresented: $isPresented) {
          Text("Sheet content")
        }
      }
    }

    let renderer = HTMLRenderer()
    XCTAssertFalse(renderer.render(SheetHost()).contains("Sheet content"))

    let presented = renderer.perform(action: 0)
    XCTAssertTrue(presented?.contains("tokmak-sheet") == true)
    XCTAssertTrue(presented?.contains("Sheet content") == true)

    let dismissed = renderer.perform(action: 1)
    XCTAssertTrue(dismissed?.contains("Show sheet") == true)
    XCTAssertFalse(dismissed?.contains("Sheet content") == true)
  }

  func testRendersAndDismissesItemSheet() {
    struct SheetItem: Identifiable {
      let id: Int
      let title: String
    }

    struct SheetHost: View {
      @State var item: SheetItem?

      var body: some View {
        Button("Show item") {
          item = SheetItem(id: 1, title: "Item sheet")
        }
        .sheet(item: $item) { item in
          Text(item.title)
        }
      }
    }

    let renderer = HTMLRenderer()
    XCTAssertFalse(renderer.render(SheetHost()).contains("Item sheet"))

    let presented = renderer.perform(action: 0)
    XCTAssertTrue(presented?.contains("Item sheet") == true)

    let dismissed = renderer.perform(action: 1)
    XCTAssertFalse(dismissed?.contains("Item sheet") == true)
  }

  func testNavigationPushesAndPops() {
    let renderer = HTMLRenderer()
    let root = NavigationStack {
      NavigationLink(destination: Text("Detail")) { Text("Open") }
    }

    let initial = renderer.render(root)
    XCTAssertTrue(initial.contains("Open"))
    XCTAssertFalse(initial.contains("Back"))

    let detail = renderer.perform(action: 0)
    XCTAssertTrue(detail?.contains("Detail") == true)
    XCTAssertTrue(detail?.contains("Back") == true)

    let returned = renderer.perform(action: 0)
    XCTAssertTrue(returned?.contains("Open") == true)
    XCTAssertFalse(returned?.contains("Back") == true)
  }

  func testSliderUpdatesBinding() {
    struct SliderHost: View {
      @State var value = 0.25
      var body: some View { Slider(value: $value) }
    }

    let renderer = HTMLRenderer()
    XCTAssertTrue(renderer.render(SliderHost()).contains("value=\"250\""))
    XCTAssertTrue(renderer.performText(action: 0, value: "750")?.contains("value=\"750\"") == true)
  }

  func testTextFieldUpdatesBinding() {
    struct FieldHost: View {
      @State var value = "Initial"
      var body: some View { TextField("Name", text: $value) }
    }

    let renderer = HTMLRenderer()
    XCTAssertTrue(renderer.render(FieldHost()).contains("value=\"Initial\""))
    XCTAssertTrue(renderer.performText(action: 0, value: "Typed")?.contains("value=\"Typed\"") == true)
  }
}
