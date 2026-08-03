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

/// The vector drawing a renderer can carry out with the shapes it already
/// rasterizes. A path keeps whole figures whole rather than flattening them, so
/// a renderer draws an ellipse as an ellipse and only lines need a polygon.
public struct Path: Equatable {
  public enum _Element: Equatable {
    case move(CGPoint)
    case line(CGPoint)
    case close
    case rect(CGRect)
    case ellipse(CGRect)
    case roundedRect(CGRect, CGFloat)
  }

  public private(set) var _elements: [_Element] = []

  public init() {}

  public init(_ rect: CGRect) {
    _elements = [.rect(rect)]
  }

  public init(ellipseIn rect: CGRect) {
    _elements = [.ellipse(rect)]
  }

  public init(roundedRect rect: CGRect, cornerRadius: CGFloat) {
    _elements = [.roundedRect(rect, cornerRadius)]
  }

  public mutating func move(to point: CGPoint) {
    _elements.append(.move(point))
  }

  public mutating func addLine(to point: CGPoint) {
    _elements.append(.line(point))
  }

  public mutating func closeSubpath() {
    _elements.append(.close)
  }
}

/// What a `Canvas` draws into. Newton's subset paints paths in a colour; images,
/// text, gradients, layers, and transforms are not resolved.
public struct GraphicsContext {
  public struct Shading {
    public let _color: Color

    public static func color(_ color: Color) -> Shading {
      Shading(_color: color)
    }
  }

  public enum _Operation {
    case fill(Path, Color)
    case stroke(Path, Color, CGFloat)
  }

  final class Target {
    var operations: [_Operation] = []
  }

  let _target = Target()

  public var _operations: [_Operation] { _target.operations }

  public init() {}

  public func fill(_ path: Path, with shading: Shading) {
    _target.operations.append(.fill(path, shading._color))
  }

  public func stroke(_ path: Path, with shading: Shading, lineWidth: CGFloat = 1) {
    _target.operations.append(.stroke(path, shading._color, lineWidth))
  }
}

public extension GraphicsContext {
  /// Resolve the drawing into the two primitives a renderer already has: a
  /// figure inscribed in a rectangle, and a horizontal span of a closed figure.
  /// Every renderer replays a canvas this way, so none carries path geometry.
  /// `stroke` is the line width a figure is drawn with, and zero fills it.
  func _resolve(
    figure: (CGRect, _ShapeKind, CGFloat, Color) -> Void,
    span: (Int, Int, Int, Color) -> Void
  ) {
    for operation in _operations {
      let path: Path
      let color: Color
      let hollow: CGFloat
      switch operation {
      case let .fill(value, tint):
        path = value
        color = tint
        hollow = 0
      case let .stroke(value, tint, width):
        path = value
        color = tint
        hollow = width
      }
      var points: [CGPoint] = []
      for element in path._elements {
        switch element {
        case let .rect(rect):
          figure(rect, .unknown, hollow, color)
        case let .ellipse(rect):
          figure(rect, .circle, hollow, color)
        case let .roundedRect(rect, radius):
          figure(rect, .roundedRectangle(radius), hollow, color)
        case let .move(point), let .line(point):
          points.append(point)
        case .close:
          Self.scan(points, color, span)
          points.removeAll(keepingCapacity: true)
        }
      }
      Self.scan(points, color, span)
    }
  }

  /// The rows a closed figure covers, between its outermost crossings.
  private static func scan(
    _ points: [CGPoint],
    _ color: Color,
    _ span: (Int, Int, Int, Color) -> Void
  ) {
    guard points.count > 2 else { return }
    var top = Int(points[0].y)
    var bottom = top
    for point in points {
      top = min(top, Int(point.y))
      bottom = max(bottom, Int(point.y))
    }
    for y in top...bottom {
      // Every edge the row crosses, in order, filled between alternate pairs:
      // the even-odd rule, so a concave outline keeps its notch.
      var crossings: [Int] = []
      for index in points.indices {
        let start = points[index]
        let end = points[(index + 1) % points.count]
        let y0 = Int(start.y)
        let y1 = Int(end.y)
        guard y0 != y1, min(y0, y1) <= y, y < max(y0, y1) else { continue }
        crossings.append(Int(start.x) + (Int(end.x) - Int(start.x)) * (y - y0) / (y1 - y0))
      }
      crossings.sort()
      var index = 0
      while index + 1 < crossings.count {
        let width = crossings[index + 1] - crossings[index]
        if width > 0 { span(crossings[index], y, width, color) }
        index += 2
      }
    }
  }
}

/// Immediate-mode drawing, sized by the space it is given. Symbols, opacity and
/// colour modes are not part of Newton's subset.
public struct Canvas: _PrimitiveView {
  public let renderer: (inout GraphicsContext, CGSize) -> Void

  public init(renderer: @escaping (inout GraphicsContext, CGSize) -> Void) {
    self.renderer = renderer
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.canvas(renderer)
  }
}
