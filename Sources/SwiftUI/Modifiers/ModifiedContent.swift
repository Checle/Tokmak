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

protocol ModifiedContentProtocol {}

/// A value with a modifier applied to it.
public struct ModifiedContent<Content, Modifier>: ModifiedContentProtocol {
  public var environment = EnvironmentValues()

  public typealias Body = Never
  public private(set) var content: Content
  public private(set) var modifier: Modifier

  public init(content: Content, modifier: Modifier) {
    self.content = content
    self.modifier = modifier
  }
}

extension ModifiedContent: EnvironmentReader where Modifier: EnvironmentReader {
  mutating func setContent(from values: EnvironmentValues) {
    modifier.setContent(from: values)
  }
}

extension ModifiedContent: View, GroupView, ParentView where Content: View, Modifier: ViewModifier {
  public var body: Body {
    neverBody("ModifiedContent<View, ViewModifier>")
  }

  public var children: [AnyView] {
    [AnyView(content)]
  }

  public func _makeView(_ context: inout _ViewContext) {
    #if hasFeature(Embedded)
    if let modifier = modifier as? _AppearanceActionModifier {
      context.appearance(
        appear: modifier.appear,
        disappear: modifier.disappear,
        content: content
      )
    } else if let modifier = modifier as? _BackgroundLayout {
      context.background(modifier.color, content: content)
    } else if let modifier = modifier as? _PaddingLayout {
      context.padding(edges: modifier.edges, insets: modifier.insets, content: content)
    } else if let modifier = modifier as? _FrameLayout {
      context.frame(
        width: modifier.width,
        height: modifier.height,
        fillWidth: modifier.fillWidth,
        fillHeight: modifier.fillHeight,
        alignment: modifier.alignment,
        target: content.tokmakFrameSizedTarget,
        content: content
      )
    } else if let modifier = modifier as? _ForegroundStyleLayout {
      context.foregroundStyle(modifier.color, content: content)
    } else if let modifier = modifier as? _MultilineTextAlignmentLayout {
      context.multilineTextAlignment(modifier.alignment, content: content)
    } else if let modifier = modifier as? _PreviewInterfaceOrientationLayout {
      context.orientation(modifier.value, content: content)
    } else if let modifier = modifier as? _ClipShapeLayout<Circle> {
      context.clipShape(modifier.shape, content: content)
    } else if let modifier = modifier as? _ClipShapeLayout<RoundedRectangle> {
      context.clipShape(modifier.shape, content: content)
    } else if let modifier = modifier as? _ClipShapeLayout<Capsule> {
      context.clipShape(modifier.shape, content: content)
    } else if let modifier = modifier as? _ButtonStyleLayout<PlainButtonStyle> {
      context.buttonStyle(modifier.style, content: content)
    } else {
      context.visit(content)
    }
    #else
    if let modifier = modifier as? _AppearanceActionModifier {
      context.appearance(
        appear: modifier.appear,
        disappear: modifier.disappear,
        content: content
      )
    } else if Modifier.Body.self == Never.self {
      context.visit(content)
    } else {
      context.visit(modifier.body(content: .init(modifier: modifier, view: content)))
    }
    #endif
  }

}

extension ModifiedContent: _TokmakToolbarProvider where Content: View, Modifier: ViewModifier {
  var tokmakToolbarItems: _ViewContent? {
    (content as? _TokmakToolbarProvider)?.tokmakToolbarItems
  }
}

public struct _AppearanceActionModifier: ViewModifier {
  public let appear: (() -> Void)?
  public let disappear: (() -> Void)?

  public typealias Body = Never

  public init(appear: (() -> Void)?, disappear: (() -> Void)?) {
    self.appear = appear
    self.disappear = disappear
  }
}

public extension View {
  func onAppear(perform action: (() -> Void)? = nil) -> some View {
    modifier(_AppearanceActionModifier(appear: action, disappear: nil))
  }

  func onDisappear(perform action: (() -> Void)? = nil) -> some View {
    modifier(_AppearanceActionModifier(appear: nil, disappear: action))
  }
}

extension ModifiedContent: ViewModifier where Content: ViewModifier, Modifier: ViewModifier {
  public func body(content: _ViewModifier_Content<Self>) -> Never {
    neverBody("ModifiedContent<ViewModifier, ViewModifier>")
  }
}

public extension ViewModifier {
  func concat<T>(_ modifier: T) -> ModifiedContent<Self, T> where T: ViewModifier {
    .init(content: self, modifier: modifier)
  }
}
