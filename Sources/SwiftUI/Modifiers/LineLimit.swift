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

public extension View {
  func lineLimit(_ number: Int?) -> some View {
    modifier(_LineLimitLayout(number))
  }

  func lineLimit(_ number: Int) -> some View {
    lineLimit(Optional(number))
  }

  func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View {
    self
  }

  func minimumScaleFactor(_ factor: CGFloat) -> some View {
    modifier(_MinimumScaleFactorLayout(factor))
  }
}

public struct _LineLimitLayout: ViewModifier {
  public let number: Int?

  public init(_ number: Int?) {
    self.number = number
  }

  public func body(content: Content) -> some View {
    _LineLimitView(content: content, number: number)
  }
}

public struct _LineLimitView<Content: View>: View {
  public let content: Content
  public let number: Int?

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.lineLimit(number, content: content)
  }
}

public struct _MinimumScaleFactorLayout: ViewModifier {
  public let factor: CGFloat

  public init(_ factor: CGFloat) {
    self.factor = factor
  }

  public func body(content: Content) -> some View {
    _MinimumScaleFactorView(content: content, factor: factor)
  }
}

public struct _MinimumScaleFactorView<Content: View>: View {
  public let content: Content
  public let factor: CGFloat

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.minimumScaleFactor(factor, content: content)
  }
}
