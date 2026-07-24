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

public struct _PickerElement {
  public let titles: [String]
  public let selected: () -> Int
  public let select: (Int) -> Void
}

public struct _PickerOption<Value: Hashable>: _PrimitiveView {
  let title: String
  let value: Value
}

public extension Text {
  func tag<Value: Hashable>(_ value: Value) -> _PickerOption<Value> {
    _PickerOption(title: _TextProxy(self).rawText, value: value)
  }
}

public struct Picker<Label: View, SelectionValue: Hashable>: _PrimitiveView {
  let element: _PickerElement

  init(element: _PickerElement) {
    self.element = element
  }

  public init(
    selection: Binding<SelectionValue>,
    @ViewBuilder content: () -> _TupleView2<_PickerOption<SelectionValue>, _PickerOption<SelectionValue>>,
    @ViewBuilder label: () -> Label
  ) {
    let choices = content()
    let values = [choices.c0.value, choices.c1.value]
    element = _PickerElement(
      titles: [choices.c0.title, choices.c1.title],
      selected: { values.firstIndex(of: selection.wrappedValue) ?? 0 },
      select: { index in
        if values.indices.contains(index) { selection.wrappedValue = values[index] }
      }
    )
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.picker(element)
  }
}

public extension Picker where Label == Text {
  init<S: StringProtocol>(
    _ title: S,
    selection: Binding<SelectionValue>,
    @ViewBuilder content: () -> _TupleView2<_PickerOption<SelectionValue>, _PickerOption<SelectionValue>>
  ) {
    self.init(selection: selection, content: content) { Text(title) }
  }
}

public extension Picker where Label == Text, SelectionValue == String {
  /// Choose among an arbitrary number of string options — a dropdown of however
  /// many candidates there are, past the two-option builder form.
  init<S: StringProtocol>(_ title: S, selection: Binding<String>, options: [String]) {
    self.init(element: _PickerElement(
      titles: options,
      selected: { options.firstIndex(of: selection.wrappedValue) ?? 0 },
      select: { index in
        if options.indices.contains(index) { selection.wrappedValue = options[index] }
      }
    ))
  }
}
