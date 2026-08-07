import SwiftUI

@MainActor public final class HTMLRenderer {
  private var rootFiber = FiberNode()
  private var actions: [() -> Void] = []
  private var textActions: [(String) -> Void] = []
  private var renderRoot: (() -> String)?

  public init() {}

  public func render<V: View>(_ view: V) -> String {
    renderRoot = { [self] in renderPass(view) }
    return renderPass(view)
  }

  public func perform(action id: Int) -> String? {
    guard actions.indices.contains(id) else { return nil }
    actions[id]()
    return renderRoot?()
  }

  public func performText(action id: Int, value: String) -> String? {
    guard textActions.indices.contains(id) else { return nil }
    textActions[id](value)
    return renderRoot?()
  }

  private func renderPass<V: View>(_ view: V) -> String {
    actions.removeAll(keepingCapacity: true)
    textActions.removeAll(keepingCapacity: true)
    let backend = HTMLBackend(renderer: self)
    var context = _ViewContext(backend: backend, root: rootFiber)
    context.visit(view)
    context.finish()
    return backend.output
  }

  fileprivate func register(action: @escaping () -> Void) -> Int {
    actions.append(action)
    return actions.count - 1
  }

  fileprivate func registerText(action: @escaping (String) -> Void) -> Int {
    textActions.append(action)
    return textActions.count - 1
  }

  fileprivate func requestRedraw() {
    _ = renderRoot?()
  }
}

@MainActor private final class HTMLBackend: _ViewBackend {
  let renderer: HTMLRenderer
  var output = ""
  var redraw: () -> Void { renderer.requestRedraw }

  init(renderer: HTMLRenderer) {
    self.renderer = renderer
  }

  /// A canvas becomes the SVG of the same drawing, on the same unit square.
  private func draw(_ paint: (inout GraphicsContext, CGSize) -> Void) {
    var context = GraphicsContext()
    paint(&context, CGSize(width: 24, height: 24))
    output += "<svg viewBox=\"0 0 24 24\" width=\"24\" height=\"24\" fill=\"currentColor\">"
    context._resolve(
      figure: { rect, kind, stroke, _ in
        let paint = stroke > 0
          ? " fill=\"none\" stroke=\"currentColor\" stroke-width=\"\(stroke)\""
          : ""
        let frame = "x=\"\(rect.origin.x)\" y=\"\(rect.origin.y)\""
          + " width=\"\(rect.size.width)\" height=\"\(rect.size.height)\""
        switch kind {
        case .circle, .capsule:
          self.output += "<ellipse cx=\"\(rect.origin.x + rect.size.width / 2)\""
            + " cy=\"\(rect.origin.y + rect.size.height / 2)\""
            + " rx=\"\(rect.size.width / 2)\" ry=\"\(rect.size.height / 2)\"\(paint)/>"
        case let .roundedRectangle(radius):
          self.output += "<rect \(frame) rx=\"\(radius)\"\(paint)/>"
        case .unknown:
          self.output += "<rect \(frame)\(paint)/>"
        }
      },
      span: { x, y, width, _ in
        self.output += "<rect x=\"\(x)\" y=\"\(y)\" width=\"\(width)\" height=\"1\"/>"
      }
    )
    output += "</svg>"
  }

  func begin(_ element: _ViewElement, _ fiber: FiberNode) -> Bool {
    switch element {
    // Static HTML carries no key handling, so `.keyPress` joins the elements
    // that contribute no markup of their own.
    case .body, .native, .vStack, .hStack, .inlineFlow, .zStack, .tabView,
         .tabItem, .spacer, .divider, .textEditor, .list,
         .navigationStack, .scrollView, .contentUnavailable,
         .filledShape, .frame, .padding, .clipShape, .background,
         .foregroundStyle, .plainButtonStyle, .multilineTextAlignment,
         .minimumScaleFactor, .lineLimit, .geometry, .focusable,
         .orientation, .cover, .identity, .appearance, .trueContent, .falseContent,
         .navigationBar, .toolbarItem, .keyPress, .tabLabel, .tabBar, .focus:
      break
    case let .image(image):
      if let symbol = Image._symbol(image.source) { draw(symbol) }
    case let .asyncImage(url):
      // A browser fetches a picture better than this can: it is given the
      // address and left to it.
      output += "<img src=\"\(escape(url))\">"

    case let .canvas(paint):
      draw(paint)
    case let .text(text):
      output += "<span>\(escape(_TextProxy(text).rawText))</span>"
    case let .textField(field):
      let id = renderer.registerText { field.text.wrappedValue = $0 }
      output += "<input type=\"text\" placeholder=\"\(escape(field.title))\" value=\"\(escape(field.text.wrappedValue))\" data-tokmak-text-action=\"\(id)\">"
    case let .button(action):
      let id = renderer.register(action: action)
      output += "<button data-tokmak-action=\"\(id)\">"
    case let .navigationLink(action):
      let id = renderer.register(action: action)
      output += "<button data-tokmak-action=\"\(id)\">"
    case let .navigationBack(action):
      let id = renderer.register(action: action)
      output += "<button data-tokmak-action=\"\(id)\">&lt; Back</button>"
    case let .picker(picker):
      let id = renderer.registerText { value in
        if let index = Int(value) { picker.select(index) }
      }
      output += "<select data-tokmak-text-action=\"\(id)\">"
      for index in picker.titles.indices {
        let selected = index == picker.selected() ? " selected" : ""
        output += "<option value=\"\(index)\"\(selected)>\(escape(picker.titles[index]))</option>"
      }
      output += "</select>"
    case let .slider(slider):
      let id = renderer.registerText { value in
        if let value = Double(value) { slider.setValue(value / 1000) }
      }
      let value = Int((max(0, min(1, slider.value())) * 1000).rounded())
      output += "<input type=\"range\" min=\"0\" max=\"1000\" value=\"\(value)\" data-tokmak-text-action=\"\(id)\">"
    case let .sheet(dismiss):
      let id = renderer.register(action: dismiss)
      output += "<div class=\"tokmak-sheet-overlay\"><div class=\"tokmak-sheet\" role=\"dialog\" aria-modal=\"true\"><button class=\"tokmak-sheet-dismiss\" aria-label=\"Dismiss\" data-tokmak-action=\"\(id)\">Dismiss</button><div class=\"tokmak-sheet-content\">"
    }
    return true
  }

  func end(_ element: _ViewElement, _ fiber: FiberNode) {
    switch element {
    case .button, .navigationLink:
      output += "</button>"
    case .sheet:
      output += "</div></div></div>"
    default:
      break
    }
  }

  func remove(_ fibers: [FiberNode]) {}
}


private func escape(_ value: String) -> String {
  var escaped = ""
  for character in value {
    switch character {
    case "&": escaped += "&amp;"
    case "<": escaped += "&lt;"
    case ">": escaped += "&gt;"
    default: escaped.append(character)
    }
  }
  return escaped
}

private func escapeAttribute(_ value: String) -> String {
  var escaped = ""
  for character in value {
    switch character {
    case "&": escaped += "&amp;"
    case "<": escaped += "&lt;"
    case ">": escaped += "&gt;"
    case "\"": escaped += "&quot;"
    default: escaped.append(character)
    }
  }
  return escaped
}
