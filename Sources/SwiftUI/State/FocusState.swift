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

/// Where focus is, as a view's own value: the renderer says which control holds
/// it, and a view reads that here rather than asking the renderer anything.
@propertyWrapper
public struct FocusState<Value: Hashable>: DynamicProperty {
  /// The binding a control is given, so it can say it is the one in focus.
  @propertyWrapper
  public struct Binding {
    let get: () -> Value
    let set: (Value) -> Void
    /// What the value is when nothing this binding names holds focus.
    let none: Value

    public var wrappedValue: Value {
      get { get() }
      nonmutating set { set(newValue) }
    }

    public var projectedValue: Binding { self }
  }

  private let state: State<Value>
  private let none: Value

  public init(
    fileID: StaticString = #fileID,
    line: UInt = #line,
    column: UInt = #column
  ) where Value == Bool {
    state = State(wrappedValue: false, fileID: fileID, line: line, column: column)
    none = false
  }

  public init<T: Hashable>(
    fileID: StaticString = #fileID,
    line: UInt = #line,
    column: UInt = #column
  ) where Value == T? {
    state = State(wrappedValue: nil, fileID: fileID, line: line, column: column)
    none = nil
  }

  public var wrappedValue: Value {
    get { state.wrappedValue }
    nonmutating set {
      guard newValue != state.wrappedValue else { return }
      state.wrappedValue = newValue
    }
  }

  public var projectedValue: Binding {
    Binding(get: { wrappedValue }, set: { wrappedValue = $0 }, none: none)
  }
}

extension FocusState: _TokmakLinkableStorage {
  func _linkToActiveContext() { state._linkToActiveContext() }
}

/// A view that hears whether the control it wraps holds focus.
public struct _FocusedView<Content: View>: View {
  let content: Content
  let report: (Bool) -> Void

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.focus(report, content: content)
  }
}

public extension View {
  /// Bind this control's focus to `value`: while it holds focus the binding
  /// carries `value`, and when focus leaves the binding gives it up.
  func focused<Value: Hashable>(
    _ binding: FocusState<Value>.Binding,
    equals value: Value
  ) -> some View {
    _FocusedView(content: self) { isFocused in
      if isFocused {
        binding.wrappedValue = value
      } else if binding.wrappedValue == value {
        binding.wrappedValue = binding.none
      }
    }
  }

  func focused(_ condition: FocusState<Bool>.Binding) -> some View {
    focused(condition, equals: true)
  }
}
