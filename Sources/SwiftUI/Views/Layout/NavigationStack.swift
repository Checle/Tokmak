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




public struct NavigationStack<Content: View>: View {
  public let content: Content

  public init(@ViewBuilder content: () -> Content) {
    self.content = content()
  }

  public var body: Content {
    content
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.navigationStack(content)
  }


}

public struct NavigationLink<Label: View, Destination: View>: View {
  public let destination: Destination
  public let label: Label

  public init(destination: Destination, @ViewBuilder label: () -> Label) {
    self.destination = destination
    self.label = label()
  }

  public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {
    self.destination = destination()
    self.label = label()
  }

  public var body: Label {
    label
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.navigationLink(destination: destination, label: label)
  }


}

public extension View {
  func navigationTitle(_ title: String) -> some View {
    self
  }

  @_alwaysEmitIntoClient
  func toolbar<Items: View>(@ViewBuilder content: () -> Items) -> some View {
    _ToolbarView(content: self, items: content())
  }
}

/// Apple's toolbar declarations have their own result-builder spelling. The
/// renderer still receives views, so the shim can use its existing builder.
public typealias ToolbarContent = View
public typealias ToolbarContentBuilder = ViewBuilder

public struct ToolbarItemPlacement: Equatable {
  private let value: UInt8

  private init(_ value: UInt8) { self.value = value }

  nonisolated(unsafe) public static let automatic = Self(0)
  nonisolated(unsafe) public static let principal = Self(1)
  nonisolated(unsafe) public static let topBarLeading = Self(2)
  nonisolated(unsafe) public static let topBarTrailing = Self(3)
  nonisolated(unsafe) public static let cancellationAction = Self(4)
  nonisolated(unsafe) public static let confirmationAction = Self(5)
}

public struct ToolbarItem<Content: View>: View {
  public let placement: ToolbarItemPlacement
  public let content: Content

  public init(
    placement: ToolbarItemPlacement = .automatic,
    @ViewBuilder content: () -> Content
  ) {
    self.placement = placement
    self.content = content()
  }

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.toolbarItem(placement, content: content)
  }
}

@usableFromInline
struct _ToolbarView<Content: View, Items: View>: View {
  @usableFromInline let content: Content
  @usableFromInline let items: Items

  @usableFromInline
  init(content: Content, items: Items) {
    self.content = content
    self.items = items
  }

  @usableFromInline
  var body: Content { content }

  @usableFromInline
  func _makeView(_ context: inout _ViewContext) {
    context.toolbar(_ViewContent(items), content: content)
  }
}
