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


public struct TextField: _PrimitiveView {
  public let title: String
  public let text: Binding<String>
  public let submit: (() -> Void)?

  public init(_ title: String, text: Binding<String>, submit: (() -> Void)? = nil) {
    self.title = title
    self.text = text
    self.submit = submit
  }

  public var body: Never {
    neverBody("TextField")
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.textField(self)
  }


}

public extension TextField {
  func onSubmit(_ action: @escaping () -> Void) -> TextField {
    TextField(title, text: text, submit: action)
  }
}

public struct SecureField: _PrimitiveView {
  private let field: TextField

  public init<S: StringProtocol>(_ title: S, text: Binding<String>) {
    field = TextField(String(title), text: text)
  }

  private init(field: TextField) {
    self.field = field
  }

  public var body: Never {
    neverBody("SecureField")
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.secureField(field)
  }
}

public extension SecureField {
  func onSubmit(_ action: @escaping () -> Void) -> SecureField {
    SecureField(field: field.onSubmit(action))
  }
}
