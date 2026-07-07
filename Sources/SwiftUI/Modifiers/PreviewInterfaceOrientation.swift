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

public struct _PreviewInterfaceOrientationLayout: ViewModifier {
  public let value: InterfaceOrientation

  public init(_ value: InterfaceOrientation) {
    self.value = value
  }

  public func body(content: Content) -> some View {
    _PreviewInterfaceOrientationView(content: content, value: value)
  }
}

public struct _PreviewInterfaceOrientationView<Content: View>: View {
  public let content: Content
  public let value: InterfaceOrientation

  public var body: Content { content }

  public func _visit<V: ViewWalker>(_ visitor: inout V) {
    visitor.visitPreviewInterfaceOrientationView(self)
  }
}

public extension View {
  /// Declares the interface orientation of this hierarchy. Renderers driving a
  /// rotatable display honor it while the hierarchy is mounted; elsewhere it
  /// remains the preview hint it is in SwiftUI.
  func previewInterfaceOrientation(_ value: InterfaceOrientation) -> some View {
    modifier(_PreviewInterfaceOrientationLayout(value))
  }
}
