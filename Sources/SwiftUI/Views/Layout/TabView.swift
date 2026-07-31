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

/// The active-tab selection, addressed by tab index (0-based, in declaration
/// order), read and written by the presentation.
public struct _TabSelection {
  public let get: () -> Int
  public let set: (Int) -> Void
}

public struct TabView<Content: View>: View {
  public let content: Content
  let selection: _TabSelection?

  public init(@ViewBuilder content: () -> Content) {
    self.content = content()
    selection = nil
  }

  /// Drive the active tab from `selection` (the tab index), and write it back
  /// when the user switches — SwiftUI's `TabView(selection:)`.
  public init(selection: Binding<Int>, @ViewBuilder content: () -> Content) {
    self.content = content()
    self.selection = _TabSelection(
      get: { selection.wrappedValue },
      set: { selection.wrappedValue = $0 }
    )
  }

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.tabView(content, selection: selection)
  }
}

/// The label survives only as the title it stands for, so it stays out of both
/// the type and the initializer: carrying it would specialize this view once per
/// label shape without ever storing one.
public struct _TabItemView<Content: View>: View {
  public let content: Content
  public let title: String

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.tabItem(title, content: content)
  }
}

public extension View {
  func tabItem<Label: View>(@ViewBuilder _ label: () -> Label) -> some View {
    _TabItemView(content: self, title: label()._tokmakTitle ?? "")
  }
}
