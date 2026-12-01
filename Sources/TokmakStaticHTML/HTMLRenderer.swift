import SwiftUI

@MainActor public final class HTMLRenderer {
  private var rootFiber = FiberNode()
  private var actions: [() -> Void] = []
  private var textActions: [(String) -> Void] = []
  private var renderRoot: (() -> String)?

  /// Whether what is rendered can be acted on. A page that is only to be read
  /// — a snapshot of something that is already moving on its own — renders its
  /// buttons as the labels they are, with nothing to press: an action that
  /// cannot say *when* it was meant would land on whatever came next.
  public let isInteractive: Bool

  public init(interactive: Bool = true) {
    isInteractive = interactive
  }

  /// The rules the markup below is written against, to be put in the document
  /// once. The markup carries classes rather than repeating styles on every
  /// element, as Tokamak's static renderer does, so a page of a hundred stacks
  /// costs a hundred class names and not a hundred declarations.
  public static let stylesheet = """
  .tokmak-stack{display:flex;gap:var(--tokmak-stack-gap,0)}
  .tokmak-vstack{flex-direction:column}
  .tokmak-hstack{flex-direction:row}
  .tokmak-zstack{display:grid}
  .tokmak-zstack>*{grid-area:1/1}
  .tokmak-spacer{flex:1 1 auto}
  .tokmak-divider{border:none;border-top:1px solid currentColor;opacity:.25;width:100%;margin:0}
  .tokmak-scroll{overflow:auto}
  .tokmak-shape{flex:none}
  .tokmak-bar{display:flex;align-items:center;justify-content:space-between;gap:8px}
  .tokmak-tabs{display:flex;justify-content:space-around}
  .tokmak-sheet-overlay{position:fixed;inset:0;display:grid;place-items:center;background:rgba(0,0,0,.4)}
  .tokmak-sheet{background:canvas;padding:16px;max-width:90%}
  """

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

  /// Whether a pass is already running. A static render is one snapshot: a view
  /// that dirties state while it is being visited asks the backend to redraw,
  /// and answering that *during* the pass re-enters it, visits the same view,
  /// dirties again — recursion with no bottom, which on a device is a stack
  /// overflow rather than a slow page. What changed belongs to the next render.
  private var rendering = false
  private var lastOutput = ""

  private func renderPass<V: View>(_ view: V) -> String {
    guard !rendering else { return lastOutput }
    rendering = true
    defer { rendering = false }
    actions.removeAll(keepingCapacity: true)
    textActions.removeAll(keepingCapacity: true)
    let backend = HTMLBackend(renderer: self)

    var context = _ViewContext(backend: backend, root: rootFiber)
    context.visit(view)
    context.finish()
    lastOutput = backend.output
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
  /// The tags still open, so each `end` closes the one its `begin` opened.
  private var opened: [String?] = []
  var redraw: () -> Void { renderer.requestRedraw }

  init(renderer: HTMLRenderer) {
    self.renderer = renderer
  }

  /// A canvas becomes the SVG of the same drawing, on the same unit square.
  private func draw(_ paint: (inout GraphicsContext, CGSize) -> Void) {
    var context = GraphicsContext()
    paint(&context, CGSize(width: 24, height: 24))
    output += "<svg viewBox=\"0 0 2400 2400\" width=\"24\" height=\"24\" fill=\"currentColor\">"
    context._resolve(
      figure: { rect, kind, stroke, _ in
        let paint = stroke > 0
          ? " fill=\"none\" stroke=\"currentColor\" stroke-width=\"\(unit(stroke))\""
          : ""
        let frame = "x=\"\(unit(rect.origin.x))\" y=\"\(unit(rect.origin.y))\""
          + " width=\"\(unit(rect.size.width))\" height=\"\(unit(rect.size.height))\""
        switch kind {
        case .circle, .capsule:
          self.output += "<ellipse cx=\"\(unit(rect.origin.x + rect.size.width / 2))\""
            + " cy=\"\(unit(rect.origin.y + rect.size.height / 2))\""
            + " rx=\"\(unit(rect.size.width / 2))\" ry=\"\(unit(rect.size.height / 2))\"\(paint)/>"
        case let .roundedRectangle(radius):
          self.output += "<rect \(frame) rx=\"\(unit(radius))\"\(paint)/>"
        case .unknown:
          self.output += "<rect \(frame)\(paint)/>"
        }
      },
      span: { x, y, width, _ in
        // A span is already whole units; the hundredfold viewBox only scales it.
        self.output += "<rect x=\"\(x * 100)\" y=\"\(y * 100)\""
          + " width=\"\(width * 100)\" height=\"100\"/>"
      }
    )
    output += "</svg>"
  }

  func begin(_ element: _ViewElement, _ fiber: FiberNode) -> Bool {
    let depth = opened.count
    switch element {
    // Static HTML carries no key handling, so `.keyPress` joins the elements
    // that contribute no markup of their own.
    // These carry no shape of their own: they group, or they say something a
    // page cannot act on.
    case .body, .native, .textEditor, .geometry, .focusable, .orientation,
         .cover, .identity, .appearance, .trueContent, .falseContent,
         .keyPress, .focus, .plainButtonStyle, .minimumScaleFactor,
         .clipShape, .tabView, .tabLabel:
      break

    // A stack is a flex box, which is what a stack is. Alignment and spacing
    // are the two things it was given, so they are the two things it says.
    case let .vStack(alignment, spacing):
      open("div", "tokmak-stack tokmak-vstack", style: gap(spacing) + across(alignment), fiber)
    case let .hStack(alignment, spacing):
      open("div", "tokmak-stack tokmak-hstack", style: gap(spacing) + across(alignment), fiber)
    case let .inlineFlow(spacing, _):
      open("div", "tokmak-stack tokmak-hstack", style: gap(spacing), fiber)
    case .zStack:
      open("div", "tokmak-zstack", style: "", fiber)
    case .list, .navigationStack, .tabItem, .contentUnavailable:
      open("div", "tokmak-stack tokmak-vstack", style: "", fiber)
    case .navigationBar:
      open("div", "tokmak-bar", style: "", fiber)
    case .tabBar:
      open("nav", "tokmak-tabs", style: "", fiber)
    case .toolbarItem:
      open("div", "tokmak-toolbar-item", style: "", fiber)
    case .scrollView:
      open("div", "tokmak-scroll", style: "", fiber)
    case let .spacer(minimum):
      output += "<div class=\"tokmak-spacer\""
      if let minimum { output += " style=\"min-width:\(px(minimum));min-height:\(px(minimum))\"" }
      output += "></div>"
    case .divider:
      output += "<hr class=\"tokmak-divider\">"

    // A modifier is a box around what it changes, which is how CSS says the
    // same thing.
    case let .frame(width, height, _, _, alignment, _):
      var style = ""
      if let width { style += "width:\(px(width));" }
      if let height { style += "height:\(px(height));" }
      style += box(alignment)
      open("div", "tokmak-frame", style: style, fiber)
    case let .padding(edges, insets):
      open("div", "tokmak-padding", style: padding(edges, insets), fiber)
    case let .background(color):
      open("div", "tokmak-background", style: "background:\(css(color));", fiber)
    case let .foregroundStyle(color):
      open("span", "tokmak-foreground", style: "color:\(css(color));", fiber)
    case let .multilineTextAlignment(alignment):
      open("div", "tokmak-align", style: "text-align:\(along(alignment));", fiber)
    case let .lineLimit(limit):
      var style = ""
      if let limit {
        style = "display:-webkit-box;-webkit-box-orient:vertical;overflow:hidden;"
          + "-webkit-line-clamp:\(limit);"
      }
      open("span", "tokmak-line-limit", style: style, fiber)
    case let .filledShape(kind, color):
      output += "<div class=\"tokmak-shape\" style=\"background:\(css(color));"
        + radius(kind) + "\"></div>"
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
      output += "<input type=\"text\" placeholder=\"\(escapeAttribute(field.title))\""
        + " value=\"\(escapeAttribute(field.text.wrappedValue))\""
        + " name=\"tokmak-text-\(id)\" data-tokmak-text-action=\"\(id)\">"
    case let .secureField(field):
      let id = renderer.registerText { field.text.wrappedValue = $0 }
      output += "<input type=\"password\" placeholder=\"\(escapeAttribute(field.title))\""
        + " value=\"\(escapeAttribute(field.text.wrappedValue))\""
        + " name=\"tokmak-text-\(id)\" data-tokmak-text-action=\"\(id)\">"
    case let .button(action, _):
      press(action)
    case let .navigationLink(action):
      press(action)
    case let .navigationBack(action):
      press(action)
      output += "&lt; Back"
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
        if let tick = Int(value) { slider.setValue(Double(tick) / 1000) }
      }
      let value = Int((max(0, min(1, slider.value())) * 1000).rounded())
      output += "<input type=\"range\" min=\"0\" max=\"1000\" value=\"\(value)\" data-tokmak-text-action=\"\(id)\">"
    case let .sheet(dismiss):
      let id = renderer.register(action: dismiss)
      output += "<div class=\"tokmak-sheet-overlay\"><div class=\"tokmak-sheet\" role=\"dialog\" aria-modal=\"true\"><button class=\"tokmak-sheet-dismiss\" aria-label=\"Dismiss\" data-tokmak-action=\"\(id)\">Dismiss</button><div class=\"tokmak-sheet-content\">"
    case .alert:
      open("div", "tokmak-alert-overlay", style: "", fiber)
    }
    // One entry per element, so `end` always pops what its own `begin` pushed.
    if opened.count == depth { opened.append(nil) }
    return true
  }

  func end(_ element: _ViewElement, _ fiber: FiberNode) {
    let tag = opened.popLast() ?? nil
    switch element {
    case .button, .navigationLink, .navigationBack:
      output += renderer.isInteractive ? "</button>" : "</span>"
    case .sheet:
      output += "</div></div></div>"
    case .alert:
      output += "</div>"
    default:
      if let tag { output += "</\(tag)>" }
    }
  }

  /// A button, as far as this page can act. The form name is what a browser
  /// with no JavaScript submits; the data attribute is what one with it reads.
  private func press(_ action: @escaping () -> Void) {
    guard renderer.isInteractive else {
      output += "<span class=\"tokmak-button\">"
      opened.append("span")
      return
    }
    let id = renderer.register(action: action)
    output += "<button class=\"tokmak-button\" name=\"tokmak-action\" value=\"\(id)\""
      + " data-tokmak-action=\"\(id)\">"
  }

  /// Open a container, remembering its tag so `end` closes the same one.
  private func open(_ tag: String, _ classes: String, style: String, _ fiber: FiberNode) {
    _ = fiber
    output += "<\(tag) class=\"\(classes)\""
    if !style.isEmpty { output += " style=\"\(style)\"" }
    output += ">"
    opened.append(tag)
  }

  func remove(_ fibers: [FiberNode]) {}
}


/// A length as CSS writes it. Tokmak lays out in points and a browser's pixel
/// is the same nominal size, so the number carries over and only the unit is
/// added.
private func px(_ value: CGFloat) -> String {
  "\(Int(value.rounded()))px"
}

/// A drawing's coordinate, in the hundredfold viewBox above. Whole numbers
/// only: interpolating a fraction would bring Swift's float formatter with it,
/// and on the device that is flash spent on printing decimals.
private func unit(_ value: CGFloat) -> Int {
  Int((value * 100).rounded())
}

private func gap(_ spacing: CGFloat?) -> String {
  guard let spacing else { return "" }
  return "--tokmak-stack-gap:\(px(spacing));"
}

private func across(_ alignment: HorizontalAlignment) -> String {
  switch alignment {
  case .leading: return "align-items:flex-start;"
  case .trailing: return "align-items:flex-end;"
  default: return "align-items:center;"
  }
}

private func across(_ alignment: VerticalAlignment) -> String {
  switch alignment {
  case .top: return "align-items:flex-start;"
  case .bottom: return "align-items:flex-end;"
  default: return "align-items:center;"
  }
}

/// A frame holds its content where it was told to.
private func box(_ alignment: Alignment) -> String {
  var style = "display:flex;"
  switch alignment.horizontal {
  case .leading: style += "justify-content:flex-start;"
  case .trailing: style += "justify-content:flex-end;"
  default: style += "justify-content:center;"
  }
  switch alignment.vertical {
  case .top: style += "align-items:flex-start;"
  case .bottom: style += "align-items:flex-end;"
  default: style += "align-items:center;"
  }
  return style
}

private func along(_ alignment: TextAlignment) -> String {
  switch alignment {
  case .leading: return "left"
  case .trailing: return "right"
  case .center: return "center"
  }
}

private func padding(_ edges: Edge.Set, _ insets: EdgeInsets?) -> String {
  let insets = insets ?? EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
  var style = ""
  if edges.contains(.top) { style += "padding-top:\(px(insets.top));" }
  if edges.contains(.bottom) { style += "padding-bottom:\(px(insets.bottom));" }
  if edges.contains(.leading) { style += "padding-left:\(px(insets.leading));" }
  if edges.contains(.trailing) { style += "padding-right:\(px(insets.trailing));" }
  return style
}

private func radius(_ kind: _ShapeKind) -> String {
  switch kind {
  case .circle, .capsule: return "border-radius:9999px;"
  case let .roundedRectangle(radius): return "border-radius:\(px(radius));"
  case .unknown: return ""
  }
}

/// A colour as CSS writes it, resolved the way every other backend resolves it.
private func css(_ color: Color) -> String {
  let resolved = _ColorProxy(color).resolve(in: EnvironmentValues())
  let channel = { (value: Double) in Int((max(0, min(1, value)) * 255).rounded()) }
  let opacity = Int((max(0, min(1, resolved.opacity)) * 100).rounded())
  return "rgba(\(channel(resolved.red)),\(channel(resolved.green)),"
    + "\(channel(resolved.blue)),\(opacity)%)"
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
