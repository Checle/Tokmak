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

  nonisolated public init(content: Content, modifier: Modifier) {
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
    if let modifier = modifier as? _EnvironmentValuesWritingModifier {
      context.transformEnvironment(modifier.transform, content: content)
    } else if let modifier = modifier as? _AppearanceActionModifier {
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
    } else if let modifier = modifier as? _MinimumScaleFactorLayout {
      context.minimumScaleFactor(modifier.factor, content: content)
    } else if let modifier = modifier as? _KeyPressModifier {
      context.keyPress(modifier.action, content: content)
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
    if let modifier = modifier as? _EnvironmentValuesWritingModifier {
      context.transformEnvironment(modifier.transform, content: content)
    } else if let modifier = modifier as? _AppearanceActionModifier {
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

public struct KeyEquivalent: Hashable, Sendable,
  ExpressibleByExtendedGraphemeClusterLiteral, ExpressibleByUnicodeScalarLiteral
{
  public let character: Character

  public init(_ character: Character) {
    self.character = character
  }

  public init(extendedGraphemeClusterLiteral value: Character) {
    self.init(value)
  }

  public init(unicodeScalarLiteral value: Character) {
    self.init(value)
  }

  public static let pageUp: Self = "\u{F72C}"
  public static let pageDown: Self = "\u{F72D}"
  public static let upArrow: Self = "\u{F700}"
  public static let downArrow: Self = "\u{F701}"
  public static let leftArrow: Self = "\u{F702}"
  public static let rightArrow: Self = "\u{F703}"
  public static let delete: Self = "\u{8}"
  public static let deleteForward: Self = "\u{F728}"
  public static let home: Self = "\u{F729}"
  public static let end: Self = "\u{F72B}"
  public static let escape: Self = "\u{1B}"
  public static let `return`: Self = "\r"
  public static let space: Self = " "
  public static let tab: Self = "\t"
}

public struct EventModifiers: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let capsLock = Self(rawValue: 1 << 16)
  public static let shift = Self(rawValue: 1 << 17)
  public static let control = Self(rawValue: 1 << 18)
  public static let option = Self(rawValue: 1 << 19)
  public static let command = Self(rawValue: 1 << 20)
  public static let numericPad = Self(rawValue: 1 << 21)
  public static let help = Self(rawValue: 1 << 22)
  public static let function = Self(rawValue: 1 << 23)
}

public struct KeyPress: Sendable {
  public struct Phases: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let down = Self(rawValue: 1)
    public static let up = Self(rawValue: 2)
    public static let `repeat` = Self(rawValue: 4)
    public static let all: Self = [.down, .up, .repeat]
  }

  public enum Result: Hashable, Sendable {
    case handled
    case ignored
  }

  public let key: KeyEquivalent
  public let modifiers: EventModifiers
  public let characters: String
  public let phase: Phases

  fileprivate init(_ raw: UInt32, modifiers: EventModifiers = []) {
    let value: UInt32 = raw == 10 ? 13 : raw
    let scalar = UnicodeScalar(value) ?? "?"
    key = KeyEquivalent(Character(String(scalar)))
    self.modifiers = modifiers
    characters = raw >= 0x20 && raw < 0x7F ? String(scalar) : ""
    phase = .down
  }
}

private final class _KeyPressAction: @unchecked Sendable {
  let call: (UInt32, UInt32) -> Bool
  init(_ call: @escaping (UInt32, UInt32) -> Bool) { self.call = call }
}

public struct _KeyPressModifier: ViewModifier {
  nonisolated private let storage: _KeyPressAction
  var action: (UInt32, UInt32) -> Bool { storage.call }

  nonisolated init(action: @escaping (UInt32, UInt32) -> Bool) {
    storage = _KeyPressAction(action)
  }

  public func body(content: Content) -> some View {
    _KeyPressView(content: content, action: action)
  }
}

public struct _KeyPressView<Content: View>: View {
  let content: Content
  let action: (UInt32, UInt32) -> Bool

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.keyPress(action, content: content)
  }
}

public extension View {
  nonisolated func onKeyPress(
    phases: KeyPress.Phases,
    action: @escaping (KeyPress) -> KeyPress.Result
  ) -> some View {
    modifier(_KeyPressModifier {
      guard phases.contains(.down) else { return false }
      return action(KeyPress($0, modifiers: EventModifiers(rawValue: Int($1)))) == .handled
    })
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
