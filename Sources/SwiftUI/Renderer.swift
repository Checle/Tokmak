// Copyright 2018-2020 Tokamak contributors
// Copyright 2026 Checle LLC
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//
//  Created by Max Desiatov on 07/10/2018.
//

import Foundation

/** Renderer protocol that renderers for all platforms must implement.
 */
public protocol Renderer: AnyObject {
  /** Views are rendered to platform-specific targets with a renderer.
   */
  associatedtype TargetType: Target

  func render<V: View>(_ view: V)
}

@MainActor public struct _ViewContent {
  private let visitContent: (inout _ViewContext) -> Void

  public init<V: View>(_ view: V) {
    visitContent = { $0.visit(view) }
  }

  public func visit(_ context: inout _ViewContext) {
    visitContent(&context)
  }
}

@MainActor public struct _NativeElement {
  private let makeTarget: (UnsafeMutableRawPointer, UnsafeMutableRawPointer) -> UnsafeMutableRawPointer
  private let updateTarget: (UnsafeMutableRawPointer, UnsafeMutableRawPointer) -> Void

  public init<V: NativeView>(_ view: V) {
    makeTarget = view._nativeNew
    updateTarget = view._nativeUpdate
  }

  public func make(
    renderer: UnsafeMutableRawPointer,
    parent: UnsafeMutableRawPointer
  ) -> UnsafeMutableRawPointer {
    makeTarget(renderer, parent)
  }

  public func update(renderer: UnsafeMutableRawPointer, target: UnsafeMutableRawPointer) {
    updateTarget(renderer, target)
  }
}

public enum _ShapeKind {
  case circle
  case roundedRectangle(CGFloat)
  case capsule
  case unknown
}

public enum _ViewElement {
  case body
  case native(_NativeElement)
  case text(Text)
  case vStack(HorizontalAlignment, CGFloat?)
  case hStack(VerticalAlignment, CGFloat?)
  case inlineFlow(CGFloat, CGFloat)
  case zStack
  case tabView(_TabSelection?)
  /// A tab's page.
  case tabItem
  /// The bar of labels, emitted after every page so it is never painted over.
  case tabBar
  /// One tab's label, as the view the caller wrote. It is rendered rather than
  /// reduced to a title, so an icon beside a name survives.
  case tabLabel
  case button(() -> Void, ButtonRole?)
  case alert(() -> Void)
  case spacer(CGFloat?)
  case divider
  case image(Image)
  /// A picture that is somewhere else, by the URL it is at. What fetches it and
  /// what paints it are the renderer's, not this framework's.
  case asyncImage(String)
  case textField(TextField)
  case secureField(TextField)
  case textEditor(TextEditor)
  case picker(_PickerElement)
  case slider(_SliderElement)
  case list
  case navigationStack
  case navigationLink(() -> Void)
  case navigationBack(() -> Void)
  case scrollView(Axis.Set, Bool)
  case contentUnavailable
  case filledShape(_ShapeKind, Color)
  case frame(CGFloat?, CGFloat?, Bool, Bool, Alignment, TokmakFrameSizedTarget)
  case padding(Edge.Set, EdgeInsets?)
  case clipShape(_ShapeKind)
  case background(Color)
  case foregroundStyle(Color)
  case plainButtonStyle(Bool)
  case multilineTextAlignment(TextAlignment)
  case orientation(InterfaceOrientation)
  case sheet(() -> Void)
  case cover
  case identity
  case appearance
  case trueContent
  case falseContent
  case navigationBar
  case toolbarItem(ToolbarItemPlacement)
  case keyPress((UInt32, UInt32) -> Bool)
  /// Immediate-mode drawing, replayed by the renderer with its own rasterizer.
  case canvas((inout GraphicsContext, CGSize) -> Void)
  case minimumScaleFactor(CGFloat)
  /// Told whether the control it wraps holds focus, as `focused(_:equals:)`
  /// reports it. The renderer decides; this only carries the answer back.
  case focus((Bool) -> Void)
  /// How many lines the text it wraps may take; `nil` is as many as it needs.
  case lineLimit(Int?)
  /// Takes the space it is offered and tells its content how much that was.
  case geometry
  /// Whether what it wraps may take focus. Controls may by default; one that
  /// only moves the reader about says otherwise.
  case focusable(Bool)

  /// The tag a fiber records in `FiberNode.kind`, so a renderer can recognise an
  /// element in a tree it has already built.
  public var kind: UInt8 {
    switch self {
    case .body: 0
    case .native: 1
    case .text: 2
    case .vStack: 3
    case .hStack: 4
    case .inlineFlow: 5
    case .zStack: 6
    case .tabView: 7
    case .tabItem: 8
    case .button: 9
    case .spacer: 10
    case .divider: 11
    case .image: 12
    case .asyncImage: 49
    case .textField: 13
    case .secureField: 51
    case .textEditor: 14
    case .picker: 15
    case .list: 16
    case .navigationStack: 17
    case .navigationLink: 18
    case .navigationBack: 19
    case .scrollView: 20
    case .contentUnavailable: 21
    case .filledShape: 22
    case .frame: 23
    case .padding: 24
    case .clipShape: 25
    case .background: 26
    case .foregroundStyle: 27
    case .plainButtonStyle: 28
    case .multilineTextAlignment: 29
    case .orientation: 30
    case .sheet: 31
    case .cover: 32
    case .identity: 33
    case .appearance: 34
    case .trueContent: 35
    case .falseContent: 36
    case .navigationBar: 37
    case .toolbarItem: 38
    case .slider: 39
    case .keyPress: 40
    case .tabLabel: 41
    case .tabBar: 42
    case .canvas: 43
    case .minimumScaleFactor: 44
    case .focus: 45
    case .lineLimit: 46
    case .geometry: 47
    case .focusable: 48
    case .alert: 50
    }
  }
}

@MainActor public protocol _ViewBackend: AnyObject {
  var redraw: () -> Void { get }
  func begin(_ element: _ViewElement, _ fiber: FiberNode) -> Bool
  func end(_ element: _ViewElement, _ fiber: FiberNode)
  func remove(_ fibers: [FiberNode])
  /// How much space the backend gave the element it has just begun. Only a
  /// `GeometryReader` asks, and only about itself; a backend that lays nothing
  /// out answers with nothing, which is the truth for it.
  func offeredSize(_ fiber: FiberNode) -> CGSize
}

public extension _ViewBackend {
  func offeredSize(_ fiber: FiberNode) -> CGSize { .zero }
}

@MainActor public struct _ViewContext {
  private let backend: any _ViewBackend
  private var currentFiber: FiberNode
  private var childIndex = 0
  private var makesBody = false
  private var navigationFiber: FiberNode?
  private var alertDismiss: (() -> Void)?
  private var environment = EnvironmentValues()
  /// Set while walking a `TabView`'s content to build its bar, so a tab yields
  /// its label instead of its page.
  private var labelsOnly = false

  public init(backend: any _ViewBackend, root: FiberNode) {
    self.backend = backend
    currentFiber = root
  }

  public mutating func visit<V: View>(_ view: V) {
    let outerRequest = makesBody
    makesBody = false
    view._makeView(&self)
    let requested = makesBody
    makesBody = outerRequest
    if requested { body(view) }
  }

  mutating func makeBody() {
    makesBody = true
  }

  public mutating func finish() {
    remove(currentFiber.pruneChildren(after: childIndex - 1))
  }

  var stateFiber: FiberNode { currentFiber }
  var redraw: () -> Void { backend.redraw }

  mutating func beginBody(
    _ identity: TokmakIdentityKey?
  ) -> (FiberNode, Int, _ViewElement, Bool) {
    enter(.body, identity: identity)
  }

  mutating func endBody(_ state: (FiberNode, Int, _ViewElement, Bool)) {
    leave(state)
  }

  private mutating func body<V: View>(_ view: V) {
    let state = beginBody(view.reconciliationIdentity)
    if state.3 {
      var context = self
      withStateContext(fiber: currentFiber, redraw: redraw) {
        // Bind every dynamic property first: state read only inside a branch
        // that is not taken this pass must still have storage, or writes to it
        // from callbacks are lost.
        _tokmakLinkDynamicProperties(of: view)
        context.visit(view.body)
      }
      self = context
    }
    endBody(state)
  }

  public mutating func native<V: NativeView>(_ view: V) {
    leaf(.native(_NativeElement(view)))
  }

  public mutating func text(_ view: Text) {
    var text = view
    text.environment = environment
    leaf(.text(text))
  }

  public mutating func button<Label: View>(
    _ action: @escaping () -> Void,
    role: ButtonRole? = nil,
    label: Label
  ) {
    let action = _tokmakCaptureStateContext(action)
    let dismiss = alertDismiss
    container(.button({ action(); dismiss?() }, role), content: label)
  }

  public mutating func vStack<Content: View>(
    alignment: HorizontalAlignment,
    spacing: CGFloat?,
    content: Content
  ) {
    container(.vStack(alignment, spacing), content: content)
  }

  public mutating func hStack<Content: View>(
    alignment: VerticalAlignment,
    spacing: CGFloat?,
    content: Content
  ) {
    container(.hStack(alignment, spacing), content: content)
  }

  public mutating func inlineFlow<Content: View>(
    spacing: CGFloat,
    lineSpacing: CGFloat,
    content: Content
  ) {
    container(.inlineFlow(spacing, lineSpacing), content: content)
  }

  public mutating func zStack<Content: View>(_ content: Content) {
    container(.zStack, content: content)
  }

  /// The pages first, then the bar built from the same declarations. Walking the
  /// content twice keeps the bar a projection of the tabs rather than a second
  /// model of them, and emitting it last means a page can never paint over it.
  public mutating func tabView<Content: View>(_ content: Content, selection: _TabSelection? = nil) {
    let state = enter(.tabView(selection))
    if state.3 {
      visit(content)
      let outer = labelsOnly
      labelsOnly = true
      container(.tabBar, content: content)
      labelsOnly = outer
    }
    leave(state)
  }

  /// A tab is its page on the first walk of a `TabView`'s content and its label
  /// on the second, the one that builds the bar.
  public mutating func tabItem<Label: View, Content: View>(label: Label, content: Content) {
    if labelsOnly {
      container(.tabLabel, content: label)
    } else {
      container(.tabItem, content: content)
    }
  }

  public mutating func spacer(_ minLength: CGFloat?) { leaf(.spacer(minLength)) }
  public mutating func divider() { leaf(.divider) }
  public mutating func image(_ view: Image) { leaf(.image(view)) }

  public mutating func asyncImage(_ view: AsyncImage) {
    leaf(.asyncImage(view.url?.absoluteString ?? ""))
  }
  public mutating func textField(_ view: TextField) { leaf(.textField(view)) }
  public mutating func secureField(_ view: TextField) { leaf(.secureField(view)) }
  public mutating func textEditor(_ view: TextEditor) { leaf(.textEditor(view)) }
  public mutating func picker(_ picker: _PickerElement) { leaf(.picker(picker)) }

  public mutating func slider(_ slider: _SliderElement) { leaf(.slider(slider)) }

  public mutating func canvas(
    _ renderer: @escaping (inout GraphicsContext, CGSize) -> Void
  ) {
    leaf(.canvas(renderer))
  }

  public mutating func focus<Content: View>(
    _ report: @escaping (Bool) -> Void,
    content: Content
  ) {
    container(.focus(report), content: content)
  }

  public mutating func list<Content: View>(_ content: Content) {
    container(.list, content: content)
  }

  public mutating func navigationStack<Content: View>(_ content: Content) {
    let state = enter(.navigationStack)
    if state.3 {
      let previousNavigationFiber = navigationFiber
      navigationFiber = currentFiber
      if let destination = currentFiber.navigationPath.last {
        let fiber = currentFiber
        let redraw = self.redraw
        leaf(.navigationBack {
          _ = fiber.navigationPath.popLast()
          redraw()
        })
        destination.visit(&self)
      } else {
        _ViewContent(content).visit(&self)
      }
      navigationFiber = previousNavigationFiber
    }
    leave(state)
  }

  mutating func navigationBar(_ items: _ViewContent) {
    let state = enter(.navigationBar)
    if state.3 { items.visit(&self) }
    leave(state)
  }

  mutating func toolbar<Content: View>(_ items: _ViewContent, content: Content) {
    let state = enter(.vStack(.center, 0))
    if state.3 {
      navigationBar(items)
      visit(content)
    }
    leave(state)
  }

  public mutating func toolbarItem<Content: View>(
    _ placement: ToolbarItemPlacement,
    content: Content
  ) {
    container(.toolbarItem(placement), content: content)
  }

  public mutating func navigationLink<Label: View, Destination: View>(
    destination: Destination,
    label: Label
  ) {
    let fiber = navigationFiber
    let redraw = self.redraw
    container(.navigationLink {
      fiber?.navigationPath.append(_ViewContent(destination))
      redraw()
    }, content: label)
  }

  public mutating func scrollView<Content: View>(
    _ axes: Axis.Set,
    showsIndicators: Bool,
    content: Content
  ) {
    container(.scrollView(axes, showsIndicators), content: content)
  }

  public mutating func contentUnavailable<Content: View>(_ content: Content) {
    container(.contentUnavailable, content: content)
  }

  public mutating func filledShape<S: Shape>(_ shape: S, color: Color) {
    leaf(.filledShape(shapeKind(shape), color))
  }

  public mutating func frame<Content: View>(
    width: CGFloat?,
    height: CGFloat?,
    fillWidth: Bool,
    fillHeight: Bool,
    alignment: Alignment,
    target: TokmakFrameSizedTarget,
    content: Content
  ) {
    container(
      .frame(width, height, fillWidth, fillHeight, alignment, target),
      content: content
    )
  }

  public mutating func padding<Content: View>(
    edges: Edge.Set,
    insets: EdgeInsets?,
    content: Content
  ) {
    container(.padding(edges, insets), content: content)
  }

  public mutating func clipShape<Content: View, S: Shape>(_ shape: S, content: Content) {
    container(.clipShape(shapeKind(shape)), content: content)
  }

  public mutating func background<Content: View>(_ color: Color, content: Content) {
    container(.background(color), content: content)
  }

  public mutating func foregroundStyle<Content: View>(_ color: Color, content: Content) {
    let previous = environment
    environment.foregroundColor = color
    container(.foregroundStyle(color), content: content)
    environment = previous
  }

  public mutating func transformEnvironment<Content: View>(
    _ transform: (inout EnvironmentValues) -> Void,
    content: Content
  ) {
    let previous = environment
    transform(&environment)
    visit(content)
    environment = previous
  }

  public mutating func buttonStyle<Content: View, S: ButtonStyle>(_ style: S, content: Content) {
    container(.plainButtonStyle(style is PlainButtonStyle), content: content)
  }

  public mutating func multilineTextAlignment<Content: View>(
    _ alignment: TextAlignment,
    content: Content
  ) {
    container(.multilineTextAlignment(alignment), content: content)
  }

  public mutating func minimumScaleFactor<Content: View>(
    _ factor: CGFloat,
    content: Content
  ) {
    container(.minimumScaleFactor(factor), content: content)
  }

  public mutating func lineLimit<Content: View>(
    _ number: Int?,
    content: Content
  ) {
    container(.lineLimit(number), content: content)
  }

  public mutating func focusable<Content: View>(
    _ isFocusable: Bool,
    content: Content
  ) {
    container(.focusable(isFocusable), content: content)
  }

  /// Enter the reader, ask the backend what it was given, and let the content be
  /// built from that answer.
  public mutating func geometry<Content: View>(
    _ content: (GeometryProxy) -> Content
  ) {
    let state = enter(.geometry)
    if state.3 {
      visit(content(GeometryProxy(size: backend.offeredSize(currentFiber))))
    }
    leave(state)
  }

  public mutating func keyPress<Content: View>(
    _ action: @escaping (UInt32, UInt32) -> Bool,
    content: Content
  ) {
    container(.keyPress(_tokmakCaptureStateContext(action)), content: content)
  }

  public mutating func orientation<Content: View>(
    _ orientation: InterfaceOrientation,
    content: Content
  ) {
    container(.orientation(orientation), content: content)
  }

  public mutating func sheet<Content: View>(_ dismiss: @escaping () -> Void, content: Content) {
    container(.sheet(_tokmakCaptureStateContext(dismiss)), content: content)
  }

  public mutating func alert<Actions: View, Message: View>(
    _ dismiss: @escaping () -> Void,
    title: Text,
    actions: Actions,
    message: Message
  ) {
    let previous = alertDismiss
    let dismiss = _tokmakCaptureStateContext(dismiss)
    alertDismiss = dismiss
    container(.alert(dismiss), content: VStack(spacing: 0) {
      VStack(spacing: 7) {
        title.font(.system(size: 17, weight: .semibold))
        message.font(.system(size: 13)).foregroundColor(.secondary)
      }
      .padding(.horizontal, 16)
      .padding(.top, 20)
      .padding(.bottom, 21)
      HStack(spacing: 0) { actions }
        .frame(maxWidth: .infinity)
    })
    alertDismiss = previous
  }

  public mutating func cover<Content: View>(_ content: Content) {
    container(.cover, content: content)
  }

  public mutating func identified<Content: View>(
    _ identity: TokmakIdentityKey?,
    content: Content
  ) {
    container(.identity, identity: identity, content: content)
  }

  public mutating func appearance<Content: View>(
    appear: (() -> Void)?,
    disappear: (() -> Void)?,
    content: Content
  ) {
    let state = enter(.appearance)
    currentFiber.appear = appear
    currentFiber.disappear = disappear
    if !currentFiber.hasAppeared {
      currentFiber.hasAppeared = true
      appear?()
    }
    if state.3 { visit(content) }
    leave(state)
  }

  public mutating func trueContent<Content: View>(_ content: Content) {
    container(.trueContent, content: content)
  }

  public mutating func falseContent<Content: View>(_ content: Content) {
    container(.falseContent, content: content)
  }

  private mutating func container<Content: View>(
    _ element: _ViewElement,
    identity: TokmakIdentityKey? = nil,
    content: Content
  ) {
    let state = enter(element, identity: identity)
    if state.3 { visit(content) }
    leave(state)
  }

  private mutating func leaf(_ element: _ViewElement) {
    let state = enter(element)
    leave(state)
  }

  private mutating func enter(
    _ element: _ViewElement,
    identity: TokmakIdentityKey? = nil
  ) -> (FiberNode, Int, _ViewElement, Bool) {
    let parent = currentFiber
    let index = childIndex
    let entry = parent.reconcileChild(
      kind: element.kind,
      at: index,
      identity: identity
    )
    remove(entry.replaced.map { [$0] } ?? [])
    currentFiber = entry.fiber
    childIndex = 0
    let visitsChildren = backend.begin(element, entry.fiber)
    return (parent, index, element, visitsChildren)
  }

  private mutating func leave(_ state: (FiberNode, Int, _ViewElement, Bool)) {
    backend.end(state.2, currentFiber)
    if state.3 {
      currentFiber.hasAppeared = true
      remove(currentFiber.pruneChildren(after: childIndex - 1))
    } else if currentFiber.hasAppeared {
      // A branch its container declined to walk keeps its children and the
      // state they hold, the way an unselected tab keeps the page it was. It
      // has left the screen, though, so it disappears now and appears again
      // when the container walks it next.
      currentFiber.invokeDisappear()
    }
    currentFiber = state.0
    childIndex = state.1 + 1
  }

  private func shapeKind<S: Shape>(_ shape: S) -> _ShapeKind {
    if shape is Circle { return .circle }
    if let shape = shape as? RoundedRectangle {
      return .roundedRectangle(shape.cornerRadius)
    }
    if shape is Capsule { return .capsule }
    return .unknown
  }

  private func remove(_ fibers: [FiberNode]) {
    for fiber in fibers { fiber.invokeDisappear() }
    backend.remove(fibers)
  }
}
