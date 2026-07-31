// Copyright 2020 Tokamak contributors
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
//  Created by Max Desiatov on 07/04/2020.
//

#if hasFeature(Embedded)
import _Concurrency

/// Embedded Swift supports global actors but does not provide `MainActor`.
@globalActor public actor MainActor {
  public static let shared = MainActor()

  public nonisolated static func assumeIsolated<T>(
    _ operation: @MainActor () -> T,
    file: StaticString = #fileID,
    line: UInt = #line
  ) -> T {
    withoutActuallyEscaping(operation) {
      unsafeBitCast($0, to: (() -> T).self)()
    }
  }
}
#endif

/// A view that fully manages its own renderer-specific subtree.
/// Tokmak treats it as a leaf — no body, no child reconciliation.
///
/// The render hooks use opaque `UnsafeMutableRawPointer`s (renderer and native object)
/// so this protocol stays free of any renderer import. The renderer-specific module
/// (Graphics) provides the real implementations for its native views; embedded Swift can
/// then dispatch to them statically instead of casting to an existential renderer view.
public protocol NativeView: _PrimitiveView {
  func _nativeNew(_ renderer: UnsafeMutableRawPointer, _ parent: UnsafeMutableRawPointer) -> UnsafeMutableRawPointer
  func _nativeUpdate(_ renderer: UnsafeMutableRawPointer, _ target: UnsafeMutableRawPointer)
}

public extension NativeView {
  func _makeView(_ context: inout _ViewContext) {
    context.native(self)
  }

  // Defaults for native views that don't build a renderer object.
  func _nativeNew(_ renderer: UnsafeMutableRawPointer, _ parent: UnsafeMutableRawPointer) -> UnsafeMutableRawPointer { parent }
  func _nativeUpdate(_ renderer: UnsafeMutableRawPointer, _ target: UnsafeMutableRawPointer) {}
}

@preconcurrency @MainActor public protocol View {
  associatedtype Body: View

  @ViewBuilder
  var body: Self.Body { get }

  func _makeView(_ context: inout _ViewContext)

  /// Returns the identity of this view for reconciliation.
  var reconciliationIdentity: TokmakIdentityKey? { get }

  var tokmakFrameSizedTarget: TokmakFrameSizedTarget { get }

  /// The text this view stands for when a container has to label it — the tab
  /// bar naming a `tabItem`, for instance. A witness rather than reflection, so
  /// every renderer resolves it the same way and Embedded resolves it at all.
  var _tokmakTitle: String? { get }
}

public extension View {
  func _makeView(_ context: inout _ViewContext) {
    context.makeBody()
  }

  var reconciliationIdentity: TokmakIdentityKey? { nil }
  var tokmakFrameSizedTarget: TokmakFrameSizedTarget { .none }

  /// Most views carry no title of their own; the ones that do (`Text`, and the
  /// builder tuples that may contain one) override this.
  var _tokmakTitle: String? { nil }
}

public extension Never {
  @_spi(Tokmak)
  var body: Never {
    fatalError()
  }
  }
extension Never: View {
  public func _makeView(_ context: inout _ViewContext) {}
}

/// A `View` that offers primitive functionality, which renders its `body` inaccessible.
public protocol _PrimitiveView: View where Body == Never {
}

public extension _PrimitiveView {
  @_spi(Tokmak)
  var body: Never {
    neverBody("PrimitiveView")
  }

}

/// A marker for views that are terminal primitives in a specific renderer.
public typealias PrimitiveView = _PrimitiveView

/// A `View` type that renders with subviews, usually specified in the `Content` type argument
@MainActor public protocol ParentView {
  var children: [AnyView] { get }
}

/// A `View` type that is not rendered but "flattened", rendering all its children instead.
@MainActor protocol GroupView: ParentView {}

/// Calls `fatalError` with an explanation that a given `type` is a primitive `View`
public func neverBody(_ type: String) -> Never {
  fatalError("\(type) is a primitive `View`, you're not supposed to access its `body`.")
}
