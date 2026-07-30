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

/// The value moves in 0...1; the backend maps that onto the track. `editing` is
/// true while the knob is held, false when released, mirroring SwiftUI's
/// `onEditingChanged`.
public struct _SliderElement {
  public let value: () -> Double
  public let setValue: (Double) -> Void
  public let editingChanged: (Bool) -> Void
}

/// A draggable value control (`lv_slider`), the SwiftUI `Slider`. The dragged
/// knob and the released-at-edge signal are enough to build higher-level
/// affordances (a slide-to-confirm) without any backend-specific code.
public struct Slider: _PrimitiveView {
  let element: _SliderElement

  public init(
    value: Binding<Double>,
    in bounds: ClosedRange<Double> = 0...1,
    onEditingChanged: @escaping (Bool) -> Void = { _ in }
  ) {
    let span = bounds.upperBound - bounds.lowerBound
    element = _SliderElement(
      value: { span > 0 ? (value.wrappedValue - bounds.lowerBound) / span : 0 },
      setValue: { normalized in value.wrappedValue = bounds.lowerBound + normalized * span },
      editingChanged: onEditingChanged
    )
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.slider(element)
  }
}
