import JavaScript
import SwiftUI

@MainActor public func mount<V: View>(_ view: V, in id: String) {
  let root = JSObject.global.document.getElementById(id)
  let backend = Browser(root)
  let fiber = FiberNode()
  backend.redraw = {
    guard !backend.isRendering else {
      backend.pendingRedraw = true
      return
    }
    backend.isRendering = true
    let focusedField = backend.focusedField
    let selectionStart = backend.selectionStart
    let selectionEnd = backend.selectionEnd
    let focusedTarget = backend.focusAfterRedraw ?? backend.focusedTarget
    backend.actions.removeAll(keepingCapacity: true)
    backend.sheetDismissals.removeAll(keepingCapacity: true)
    backend.fields.removeAll(keepingCapacity: true)
    backend.fieldElements.removeAll(keepingCapacity: true)
    backend.focusTargets.removeAll(keepingCapacity: true)
    backend.geometryNodes.removeAll(keepingCapacity: true)
    backend.keyPresses.removeAll(keepingCapacity: true)
    backend.parents.append(JSObject.global.document.createDocumentFragment())
    backend.parentKinds.append(.root)
    var context = _ViewContext(backend: backend, root: fiber)
    context.visit(view)
    context.finish()
    _ = backend.parentKinds.removeLast()
    _ = root.replaceChildren(backend.parents.removeLast())
    backend.focusAfterRedraw = nil
    if let focusedField, backend.fieldElements.indices.contains(focusedField) {
      let field = backend.fieldElements[focusedField]
      _ = field.focus()
      if let selectionStart, let selectionEnd {
        _ = field.setSelectionRange(selectionStart, selectionEnd)
      }
    } else if let focusedTarget, backend.focusTargets.indices.contains(focusedTarget),
              backend.focusTargets[focusedTarget].isFocusable {
      _ = backend.focusTargets[focusedTarget].element.focus()
    } else if let first = backend.focusTargets.first(where: { $0.isFocusable }) {
      _ = first.element.focus()
    }
    backend.isRendering = false
    if backend.measureGeometry() || backend.pendingRedraw {
      backend.pendingRedraw = false
      backend.redraw()
    }
  }
  backend.redraw()
}

@MainActor private final class Browser: _ViewBackend {
  enum ParentKind { case root, hStack, vStack, wrapper, passThrough, other }
  fileprivate struct FocusTarget {
    let element: JSValue
    let isFocusable: Bool
  }

  private let root: JSValue
  var redraw: () -> Void = {}
  var parents: [JSValue] = []
  var parentKinds: [ParentKind] = []
  var actions: [() -> Void] = []
  var sheetDismissals: [() -> Void] = []
  var fields: [TextField] = []
  var fieldElements: [JSValue] = []
  fileprivate var focusTargets: [FocusTarget] = []
  fileprivate var geometryNodes: [(FiberNode, JSValue)] = []
  var keyPresses: [(UInt32, UInt32) -> Bool] = []
  private var geometrySizes: [ObjectIdentifier: CGSize] = [:]
  private var focusability: [Bool] = [true]
  private var singleLineDepth = 0
  fileprivate var isRendering = false
  fileprivate var pendingRedraw = false
  fileprivate var focusAfterRedraw: Int?
  private var resize: JSClosure?
  private var alertDepth = 0
  private var alertButtonCount = 0
  private var alertButtons: [JSValue] = []
  private var click: JSClosure?
  private var input: JSClosure?
  private var keydown: JSClosure?
  private var selection: _TabSelection?
  private var page = 0
  private var label = 0
  private var selected = 0

  private func cssColor(_ value: Color) -> String {
    let c = _ColorProxy(value).resolve(in: EnvironmentValues())
    return "rgb(\(Int(c.red * 255)) \(Int(c.green * 255)) \(Int(c.blue * 255)) / \(Int(c.opacity * 100))%)"
  }

  init(_ root: JSValue) {
    self.root = root
    _ = root.setAttribute("tabindex", "0")
    click = JSClosure { [self] args in
      let target = args[0].target.closest("button")
      if let button = target.object, let index = button.dataset.action.string.flatMap(Int.init),
         actions.indices.contains(index) {
        focusAfterRedraw = button.dataset.focus.string.flatMap(Int.init)
        actions[index]()
        redraw()
      } else if target.closest("[data-sheet-panel]").object == nil,
                let index = target.closest("[data-sheet]").dataset.sheet.string.flatMap(Int.init),
                sheetDismissals.indices.contains(index) {
        sheetDismissals[index]()
        redraw()
      } else if args[0].target.closest("[tabindex]").object == nil,
                args[0].target.tagName.string != "INPUT" {
        _ = root.focus()
      }
      return .undefined
    }
    root.onclick = .object(click!)
    input = JSClosure { [self] args in
      let target = args[0].target
      if let index = target.dataset.field.string.flatMap(Int.init),
         fields.indices.contains(index), let value = target.value.string {
        fields[index].text.wrappedValue = value
      }
      return .undefined
    }
    root.oninput = .object(input!)
    keydown = JSClosure { [self] args in
      let event = args[0]
      if event.key.string == "Enter", event.isComposing.boolean != true,
         let index = event.target.dataset.field.string.flatMap(Int.init),
         fields.indices.contains(index), let submit = fields[index].submit {
        _ = event.preventDefault()
        submit()
        redraw()
        return .undefined
      }
      let tag = event.target.tagName.string
      guard tag != "INPUT", tag != "BUTTON",
        let key = Self.keyCode(event.key.string ?? "") else { return .undefined }
      var modifiers: UInt32 = 0
      if event.shiftKey.boolean == true { modifiers |= UInt32(EventModifiers.shift.rawValue) }
      if event.controlKey.boolean == true { modifiers |= UInt32(EventModifiers.control.rawValue) }
      if event.altKey.boolean == true { modifiers |= UInt32(EventModifiers.option.rawValue) }
      if event.metaKey.boolean == true { modifiers |= UInt32(EventModifiers.command.rawValue) }
      for action in Array(keyPresses.reversed()) where action(key, modifiers) {
        _ = event.preventDefault()
        break
      }
      return .undefined
    }
    root.onkeydown = .object(keydown!)
    resize = JSClosure { [self] _ in
      redraw()
      return .undefined
    }
    _ = JSWindow.global.jsObject.addEventListener?("resize", resize!)
  }

  fileprivate var focusedField: Int? {
    let active = JSObject.global.document.activeElement
    guard active.tagName.string == "INPUT" else { return nil }
    return active.dataset.field.string.flatMap(Int.init)
  }

  fileprivate var focusedTarget: Int? {
    JSObject.global.document.activeElement.dataset.focus.string.flatMap(Int.init)
  }

  fileprivate var selectionStart: Int? {
    let active = JSObject.global.document.activeElement
    return active.selectionStart.number.map(Int.init)
  }

  fileprivate var selectionEnd: Int? {
    let active = JSObject.global.document.activeElement
    return active.selectionEnd.number.map(Int.init)
  }

  private func button(_ element: JSValue, _ action: @escaping () -> Void) {
    element.dataset.action = .string(String(actions.count))
    actions.append(action)
    focusTarget(element, isFocusable: focusability.last ?? true)
  }

  private func focusTarget(_ element: JSValue, isFocusable: Bool) {
    element.dataset.focus = .string(String(focusTargets.count))
    element.tabIndex = .number(isFocusable ? 0 : -1)
    focusTargets.append(FocusTarget(element: element, isFocusable: isFocusable))
  }

  private func expandWidth() {
    var k = parentKinds.count - 1
    while k > 0 {
      let pk = parentKinds[k]
      if pk == .passThrough { k -= 1; continue }
      guard pk == .vStack || pk == .hStack || pk == .wrapper else { break }
      var p = k - 1
      while p > 0 && parentKinds[p] == .passThrough { p -= 1 }
      if parentKinds[p] == .hStack {
        parents[k].style.flex = .string("1 1 0")
        parents[k].style.minWidth = .string("0")
      } else if parentKinds[p] == .vStack || parentKinds[p] == .wrapper {
        parents[k].style.alignSelf = .string("stretch")
        parents[k].style.width = .string("100%")
      } else {
        parents[k].style.justifySelf = .string("stretch")
        parents[k].style.width = .string("100%")
      }
      k -= 1
    }
  }

  private func expandHeight() {
    var k = parentKinds.count - 1
    while k > 0 {
      let pk = parentKinds[k]
      if pk == .passThrough { k -= 1; continue }
      guard pk == .vStack || pk == .hStack || pk == .wrapper else { break }
      var p = k - 1
      while p > 0 && parentKinds[p] == .passThrough { p -= 1 }
      if parentKinds[p] == .vStack {
        parents[k].style.flex = .string("1 1 0")
        parents[k].style.minHeight = .string("0")
      } else {
        parents[k].style.alignSelf = .string("stretch")
        parents[k].style.height = .string("100%")
      }
      k -= 1
    }
  }

  func offeredSize(_ fiber: FiberNode) -> CGSize {
    geometrySizes[ObjectIdentifier(fiber)] ?? .zero
  }

  func measureGeometry() -> Bool {
    var changed = false
    for (fiber, element) in geometryNodes {
      let rect = element.getBoundingClientRect()
      let size = CGSize(width: rect.width.number ?? 0, height: rect.height.number ?? 0)
      let key = ObjectIdentifier(fiber)
      if geometrySizes[key] != size {
        geometrySizes[key] = size
        changed = true
      }
    }
    return changed
  }

  func begin(_ item: _ViewElement, _ fiber: FiberNode) -> Bool {
    let parent = parents.last!
    var createdNode = false
    func node(_ tag: String, _ style: String = "") -> JSValue {
      createdNode = true
      let child = JSObject.global.document.createElement(tag)
      if !style.isEmpty { child.style.cssText = .string(style) }
      _ = parent.appendChild(child)
      return child
    }
    var element = parent
    var kind: ParentKind = .passThrough
    var visit = true
    let childFocusable: Bool
    if case let .focusable(isFocusable) = item { childFocusable = isFocusable }
    else { childFocusable = focusability.last ?? true }
    switch item {
    case let .text(text):
      kind = .other
      let wrap = singleLineDepth > 0 ? "white-space:pre;flex-shrink:0" : "white-space:pre-wrap;overflow-wrap:anywhere;min-width:0;flex-shrink:0"
      element = node("span", wrap)
      let proxy = _TextProxy(text)
      element.textContent = .string(proxy.rawText)
      for modifier in proxy.modifiers {
        switch modifier {
        case let .font(font):
          if let font {
            let resolved = _FontProxy(font).resolve(in: proxy.environment)
            element.style.fontSize = .string(px(resolved._size))
            element.style.fontWeight = .string(String(resolved._weight.value))
            if resolved._design == .monospaced {
              element.style.fontFamily = .string("ui-monospace, SFMono-Regular, Menlo, monospace")
            }
          }
        case let .weight(weight):
          if let weight { element.style.fontWeight = .string(String(weight.value)) }
        case let .color(tint):
          if let tint { element.style.color = .string(cssColor(tint)) }
        case let .tracking(value), let .kerning(value):
          element.style.letterSpacing = .string(px(value))
        case .italic: element.style.fontStyle = .string("italic")
        case let .underline(active, _):
          if active { element.style.textDecoration = .string("underline") }
        case let .strikethrough(active, _):
          if active { element.style.textDecoration = .string("line-through") }
        default: break
        }
      }
    case let .hStack(alignment, gap):
      kind = .hStack
      let align = alignment == .top ? "flex-start" : alignment == .bottom ? "flex-end" : "center"
      element = node("div", "display:flex;align-items:" + align + ";gap:" + px(gap ?? 0))
      if alertDepth > 0 { element.style.flexWrap = .string("wrap") }
    case let .vStack(alignment, gap):
      kind = .vStack
      let align = alignment == .leading ? "flex-start" : alignment == .trailing ? "flex-end" : "center"
      element = node("div", "display:flex;align-items:" + align + ";flex-direction:column;gap:" + px(gap ?? 0))
    case let .frame(width, height, fillWidth, fillHeight, alignment, _):
      kind = .other
      let horizontal = alignment.horizontal == .leading ? "start" : alignment.horizontal == .trailing ? "end" : "center"
      let vertical = alignment.vertical == .top ? "start" : alignment.vertical == .bottom ? "end" : "center"
      element = node("div", "display:grid;justify-items:" + horizontal + ";align-items:" + vertical)
      if let width {
        element.style.width = .string(px(width))
        element.style.flexShrink = .string("0")
        if parent.style.display.string == "grid", parent.style.justifyItems.string == "stretch" {
          let alignment = parent.style.textAlign.string
          element.style.justifySelf = .string(alignment == "left" ? "start" : alignment == "right" ? "end" : "center")
        }
      }
      if let height { element.style.height = .string(px(height)) }
      if fillWidth {
        element.style.gridTemplateColumns = .string("minmax(0,1fr)")
        element.style.justifyItems = .string("stretch")
        element.style.textAlign = .string(horizontal == "start" ? "left" : horizontal == "end" ? "right" : "center")
        if parent.style.display.string == "flex", parent.style.flexDirection.string != "column" {
          element.style.flex = .string("1 1 0")
          element.style.minWidth = .string("0")
        } else {
          element.style.width = .string("100%")
        }
        expandWidth()
      }
      if fillHeight {
        element.style.gridTemplateRows = .string("minmax(0,1fr)")
        if parent.style.display.string == "flex", parent.style.flexDirection.string == "column" {
          element.style.flex = .string("1 1 0")
          element.style.minHeight = .string("0")
        } else {
          element.style.height = .string("100%")
        }
        expandHeight()
      }
    case let .padding(edges, insets):
      kind = .wrapper
      element = node("div", "display:flex;flex-direction:column")
      let inset = insets ?? EdgeInsets(_all: 10)
      element.style.padding = .string("\(edges.contains(.top) ? px(inset.top) : "0") \(edges.contains(.trailing) ? px(inset.trailing) : "0") \(edges.contains(.bottom) ? px(inset.bottom) : "0") \(edges.contains(.leading) ? px(inset.leading) : "0")")
    case let .background(color), let .foregroundStyle(color):
      kind = .wrapper
      element = node("div", "display:flex;flex-direction:column")
      if case .background = item { element.style.background = .string(cssColor(color)) }
      else { element.style.color = .string(cssColor(color)) }
    case let .multilineTextAlignment(alignment):
      kind = .wrapper
      let value = alignment == .leading ? "left" : alignment == .trailing ? "right" : "center"
      element = node("div", "display:flex;flex-direction:column;text-align:" + value)
    case let .clipShape(shape):
      kind = .wrapper
      let radius: String
      switch shape {
      case .circle, .capsule: radius = "9999px"
      case let .roundedRectangle(value): radius = px(value)
      default: radius = "0"
      }
      element = node("div", "display:flex;flex-direction:column;border-radius:" + radius + ";overflow:hidden")
    case let .filledShape(shape, tint):
      element = node("div", "width:100%;height:100%;background:" + cssColor(tint))
      switch shape {
      case .circle, .capsule: element.style.borderRadius = .string("9999px")
      case let .roundedRectangle(value): element.style.borderRadius = .string(px(value))
      default: break
      }
    case let .button(action, role):
      element = node("button")
      button(element, action)
      if alertDepth > 0 {
        element.style.flex = .string("1 1 auto")
        element.style.minWidth = .string("50%")
        element.style.height = .string("44px")
        element.style.whiteSpace = .string("nowrap")
        element.style.textAlign = .string("center")
        element.style.fontSize = .string("17px")
        element.style.padding = .string("0 8px")
        element.style.borderTop = .string("0.5px solid rgba(0,0,0,.2)")
        if alertButtonCount % 2 == 1 {
          element.style.borderLeft = .string("0.5px solid rgba(0,0,0,.2)")
        }
        element.style.color = .string(role == .destructive ? "#ff3b30" : "#007aff")
        element.style.fontWeight = .string("400")
        alertButtons.append(element)
        alertButtonCount += 1
      }
    case .navigationStack:
      element = node("div", "display:flex;flex-direction:column;width:100%;height:100%;min-height:0")
    case let .navigationLink(action):
      element = node("button", "width:100%;text-align:left")
      button(element, action)
    case let .navigationBack(action):
      let bar = node("header", "display:flex;align-items:center;justify-content:flex-start;width:100%;height:44px;padding:0 8px;flex:none;border-bottom:0.5px solid rgba(0,0,0,.15)")
      let back = JSObject.global.document.createElement("button")
      back.style.cssText = .string("display:inline-flex;align-items:center;gap:2px;color:#007aff;font-size:17px;padding:6px 4px")
      back.innerHTML = .string((Self.symbols["chevron.left"] ?? "‹") + "<span>Back</span>")
      _ = bar.appendChild(back)
      button(back, action)
      element = bar
    case let .keyPress(action):
      kind = .other
      element = node("div", "width:100%;height:100%;min-width:0;min-height:0")
      focusTarget(element, isFocusable: childFocusable)
      keyPresses.append(action)
    case let .textField(field):
      element = node("input")
      element.type = .string("text")
      element.placeholder = .string(field.title)
      _ = element.setAttribute("aria-label", field.title)
      element.value = .string(field.text.wrappedValue)
      element.dataset.field = .string(String(fields.count))
      focusTarget(element, isFocusable: childFocusable)
      fields.append(field)
      fieldElements.append(element)
    case let .secureField(field):
      element = node("input")
      element.type = .string("password")
      element.placeholder = .string(field.title)
      _ = element.setAttribute("aria-label", field.title)
      element.value = .string(field.text.wrappedValue)
      element.dataset.field = .string(String(fields.count))
      focusTarget(element, isFocusable: childFocusable)
      fields.append(field)
      fieldElements.append(element)
    case let .tabView(binding):
      element = node("div", "display:flex;flex-direction:column;width:100%;height:100%")
      element.className = .string("tokmak-tabs")
      selection = binding
      page = 0
      label = 0
    case .tabItem:
      visit = page == (selection?.get() ?? selected)
      page += 1
      if visit {
        element = node("div", "flex:1;min-height:0;display:grid;grid-template:minmax(0,1fr)/minmax(0,1fr);place-items:stretch;overflow:hidden")
        element.className = .string("tokmak-page")
      }
    case .tabBar:
      visit = page > 1
      if visit { element = node("nav") }
    case .tabLabel:
      let index = label
      label += 1
      element = node("button")
      element.className = .string("tokmak-tab")
      _ = element.setAttribute("aria-selected", index == (selection?.get() ?? selected) ? "true" : "false")
      button(element) { [self] in selected = index; selection?.set(index) }
    case let .image(image):
      element = node("span")
      if let symbol = Self.symbols[image.source] {
        element.style.display = .string("inline-flex")
        element.style.alignItems = .string("center")
        element.style.justifyContent = .string("center")
        element.style.minWidth = .string("0")
        element.style.minHeight = .string("0")
        element.style.width = .string("100%")
        element.style.height = .string("100%")
        element.style.maxWidth = .string("24px")
        element.style.maxHeight = .string("24px")
        element.innerHTML = .string(symbol)
      } else {
        element.textContent = .string(image.source)
      }
    case let .asyncImage(url):
      kind = .other
      element = node("img", "display:block;width:100%;height:100%;max-width:100%;max-height:100%;object-fit:contain")
      if !url.isEmpty { element.src = .string(url) }
    case .divider:
      kind = .other
      element = node("hr", "width:100%;height:1px;flex:none;border:0;margin:0;background:currentColor;opacity:.25")
      expandWidth()
    case .geometry:
      kind = .other
      element = node("div", "display:block;width:100%;height:100%;min-width:0;min-height:0")
      expandWidth()
      expandHeight()
      geometryNodes.append((fiber, element))
    case .focusable:
      break
    case .spacer:
      kind = .other
      element = node("div", "flex:1;min-width:0;min-height:0")
      var idx = parentKinds.count - 1
      while idx > 0 && parentKinds[idx] == .passThrough { idx -= 1 }
      if idx > 0 {
        let stackKind = parentKinds[idx]
        if stackKind == .hStack || stackKind == .vStack {
          var k = idx
          while k > 0 {
            let pk = parentKinds[k]
            if k != idx && pk != .wrapper && pk != .passThrough { break }
            if pk != .passThrough {
              if stackKind == .hStack {
                parents[k].style.alignSelf = .string("stretch")
                parents[k].style.width = .string("100%")
              } else {
                parents[k].style.flex = .string("1 1 0")
                parents[k].style.minHeight = .string("0")
                parents[k].style.height = .string("100%")
              }
            }
            k -= 1
          }
        }
      }
    case let .lineLimit(limit):
      if let limit, limit > 0 {
        element = node("div", "min-width:0;max-width:100%;overflow:hidden")
        if limit == 1 {
          singleLineDepth += 1
          element.style.whiteSpace = .string("pre")
          element.style.textOverflow = .string("ellipsis")
        } else {
          element.style.display = .string("-webkit-box")
          _ = element.style.setProperty("-webkit-box-orient", "vertical")
          _ = element.style.setProperty("-webkit-line-clamp", String(limit))
        }
      }
    case .scrollView: element = node("div", "overflow:auto")
    case .zStack:
      element = node("div", "display:grid;place-items:center;grid-template:1fr / 1fr")
      element.className = .string("tokmak-zstack")
    case .navigationBar: element = node("header")
    case .toolbarItem: element = node("div")
    case let .sheet(dismiss):
      let overlay = node("div", "position:fixed;inset:0;z-index:1000;display:grid;align-items:end;justify-items:center;background:rgb(0 0 0 / 32%);backdrop-filter:blur(1px)")
      overlay.dataset.sheet = .string(String(sheetDismissals.count))
      sheetDismissals.append(dismiss)
      let panel = JSObject.global.document.createElement("section")
      panel.className = .string("tokmak-sheet-panel")
      panel.dataset.sheetPanel = .string("true")
      _ = panel.setAttribute("role", "dialog")
      _ = panel.setAttribute("aria-modal", "true")
      panel.style.cssText = .string("display:flex;flex-direction:column;width:min(100%,560px);max-height:calc(100% - 24px);overflow:auto;border-radius:16px 16px 0 0;background:#fff;padding:24px 24px calc(24px + env(safe-area-inset-bottom));box-shadow:0 -8px 32px rgb(0 0 0 / 16%)")
      _ = overlay.appendChild(panel)
      element = panel
    case .alert:
      let overlay = node("div", "position:fixed;inset:0;z-index:1100;display:grid;place-items:center;padding:20px;background:rgb(0 0 0 / 30%)")
      overlay.className = .string("tokmak-alert")
      let panel = JSObject.global.document.createElement("section")
      panel.className = .string("tokmak-alert-panel")
      _ = panel.setAttribute("role", "alertdialog")
      _ = panel.setAttribute("aria-modal", "true")
      panel.style.cssText = .string("display:flex;flex-direction:column;width:min(270px,100%);max-height:calc(100% - 40px);overflow:auto;border-radius:13px;background:#f9f9f9")
      _ = overlay.appendChild(panel)
      alertButtonCount = 0
      alertButtons.removeAll(keepingCapacity: true)
      alertDepth += 1
      element = panel
    default: break
    }
    if kind == .passThrough && createdNode { kind = .other }
    parents.append(element)
    parentKinds.append(kind)
    focusability.append(childFocusable)
    return visit
  }

  func end(_ element: _ViewElement, _ fiber: FiberNode) {
    if case let .lineLimit(limit) = element, limit == 1 {
      singleLineDepth = max(0, singleLineDepth - 1)
    }
    if case .alert = element {
      if let last = alertButtons.last { last.style.fontWeight = .string("600") }
      alertButtons.removeAll(keepingCapacity: true)
      alertDepth -= 1
    }
    parents.removeLast()
    parentKinds.removeLast()
    focusability.removeLast()
  }
  func remove(_ fibers: [FiberNode]) {}
  private static func keyCode(_ key: String) -> UInt32? {
    switch key {
    case "ArrowUp": return 0xF700
    case "ArrowDown": return 0xF701
    case "ArrowLeft": return 0xF702
    case "ArrowRight": return 0xF703
    case "PageUp": return 0xF72C
    case "PageDown": return 0xF72D
    case "Delete": return 0xF728
    case "Home": return 0xF729
    case "End": return 0xF72B
    case "Backspace": return 8
    case "Enter": return 13
    case "Escape": return 27
    case "Tab": return 9
    default:
      guard key.unicodeScalars.count == 1, let scalar = key.unicodeScalars.first else { return nil }
      return scalar.value
    }
  }

  private static let symbols: [String: String] = [
    "book.closed": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><path d='M5 4.5h11.5A2.5 2.5 0 0 1 19 7v13H7a2 2 0 0 1-2-2z'/><path d='M5 4.5v13A2.5 2.5 0 0 0 7.5 20M8 8h7M8 11h7'/></svg>",
    "keyboard": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><rect x='2.5' y='5.5' width='19' height='13' rx='2'/><path d='M6 9h.01M9 9h.01M12 9h.01M15 9h.01M18 9h.01M6 12h.01M9 12h.01M12 12h.01M15 12h.01M18 12h.01M8 15h8'/></svg>",
    "calendar": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><rect x='3.5' y='5' width='17' height='16' rx='2'/><path d='M7.5 3v4M16.5 3v4M3.5 9h17M8 13h.01M12 13h.01M16 13h.01M8 17h.01M12 17h.01'/></svg>",
    "phone": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><path d='M7 3.5h10a1.5 1.5 0 0 1 1.5 1.5v14a1.5 1.5 0 0 1-1.5 1.5H7A1.5 1.5 0 0 1 5.5 19V5A1.5 1.5 0 0 1 7 3.5z'/><path d='M10 17.5h4'/></svg>",
    "number": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><circle cx='12' cy='12' r='9'/><path d='M9 8h2v8M14 9h2v3h-2v4h2'/></svg>",
    "chevron.right": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='2' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><path d='m9 5 7 7-7 7'/></svg>",
    "chevron.left": "<svg viewBox='0 0 24 24' width='22' height='22' fill='none' stroke='currentColor' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><path d='m15 5-7 7 7 7'/></svg>",
    "square.and.arrow.up": "<svg viewBox='0 0 24 24' width='22' height='22' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><path d='M12 3v12M8 7l4-4 4 4'/><path d='M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7'/></svg>",
    "mappin": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><circle cx='12' cy='8' r='3.5'/><path d='M12 11.5V21'/></svg>",
    "arrow.up.right": "<svg viewBox='0 0 24 24' width='24' height='24' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round' aria-hidden='true'><path d='M7 17 17 7M9 7h8v8'/></svg>",
    "backward.fill": "<svg viewBox='0 0 24 16' width='100%' height='100%' fill='currentColor' aria-hidden='true'><path d='M12 1.5L1.5 8 12 14.5V1.5ZM22.5 1.5L12 8l10.5 6.5V1.5Z'/></svg>",
    "forward.fill": "<svg viewBox='0 0 24 16' width='100%' height='100%' fill='currentColor' aria-hidden='true'><path d='M1.5 1.5L12 8 1.5 14.5V1.5ZM12 1.5L22.5 8 12 14.5V1.5Z'/></svg>"
  ]
  private func px(_ value: CGFloat) -> String { "\(Int(value.rounded()))px" }
}
