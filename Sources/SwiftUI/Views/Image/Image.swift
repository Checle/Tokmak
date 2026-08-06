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

/// A view that renders an image source.
///
/// The source string can be interpreted by renderers as a file path, asset name,
/// or renderer-specific symbol name.
public struct Image: _PrimitiveView, Equatable {
  public let source: String

  public init(_ name: String) {
    source = name
  }

  public init(path: String) {
    source = path
  }

  public init(systemName: String) {
    source = systemName
  }

  public var body: Never {
    neverBody("Image")
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.image(self)
  }

}

public extension Image {
  enum Symbol {
    public static let warning = "\u{f071}"
    public static let image = "\u{f03e}"
    public static let list = "\u{f00b}"
    public static let file = "\u{f15b}"
    public static let directory = "\u{f07b}"
    public static let up = "\u{f077}"
    public static let down = "\u{f078}"
    public static let left = "\u{f053}"
    public static let right = "\u{f054}"
    public static let edit = "\u{f304}"
    public static let download = "\u{f019}"
    public static let upload = "\u{f093}"
    public static let ok = "\u{f00c}"
    public static let close = "\u{f00d}"
  }

  static func system(_ symbol: String) -> Image {
    Image(systemName: symbol)
  }
}

public extension Image {
  /// How Tokmak draws a system symbol where the platform has no symbol set of
  /// its own: as a canvas on the square the image is given, so every renderer
  /// gets the same mark from the same drawing.
  static func _symbol(
    _ name: String
  ) -> ((inout GraphicsContext, CGSize) -> Void)? {
    switch name {
    case "arrow.clockwise": return { context, size in
      let unit = size.width / 100
      context.stroke(
        Path(ellipseIn: CGRect(x: 12 * unit, y: 18 * unit, width: 76 * unit, height: 76 * unit)),
        with: .color(.primary),
        lineWidth: 2 * unit
      )
      // The head sits on the top of the turn, pointing the way it runs.
      var head = Path()
      head.move(to: CGPoint(x: 40 * unit, y: 2 * unit))
      head.addLine(to: CGPoint(x: 40 * unit, y: 34 * unit))
      head.addLine(to: CGPoint(x: 72 * unit, y: 18 * unit))
      head.closeSubpath()
      context.fill(head, with: .color(.primary))
    }
    case "chevron.backward", "chevron.left": return { context, size in
      let unit = size.width / 100
      var chevron = Path()
      chevron.move(to: CGPoint(x: 72 * unit, y: 6 * unit))
      chevron.addLine(to: CGPoint(x: 28 * unit, y: 50 * unit))
      chevron.addLine(to: CGPoint(x: 72 * unit, y: 94 * unit))
      chevron.addLine(to: CGPoint(x: 86 * unit, y: 80 * unit))
      chevron.addLine(to: CGPoint(x: 56 * unit, y: 50 * unit))
      chevron.addLine(to: CGPoint(x: 86 * unit, y: 20 * unit))
      chevron.closeSubpath()
      context.fill(chevron, with: .color(.primary))
    }
    case "chevron.forward", "chevron.right": return { context, size in
      let unit = size.width / 100
      var chevron = Path()
      chevron.move(to: CGPoint(x: 28 * unit, y: 6 * unit))
      chevron.addLine(to: CGPoint(x: 72 * unit, y: 50 * unit))
      chevron.addLine(to: CGPoint(x: 28 * unit, y: 94 * unit))
      chevron.addLine(to: CGPoint(x: 14 * unit, y: 80 * unit))
      chevron.addLine(to: CGPoint(x: 44 * unit, y: 50 * unit))
      chevron.addLine(to: CGPoint(x: 14 * unit, y: 20 * unit))
      chevron.closeSubpath()
      context.fill(chevron, with: .color(.primary))
    }
    case "xmark": return { context, size in
      let unit = size.width / 100
      // Two bars rather than one crossed figure: the even-odd rule would take
      // the crossing out of a single path.
      var down = Path()
      down.move(to: CGPoint(x: 18 * unit, y: 4 * unit))
      down.addLine(to: CGPoint(x: 96 * unit, y: 82 * unit))
      down.addLine(to: CGPoint(x: 82 * unit, y: 96 * unit))
      down.addLine(to: CGPoint(x: 4 * unit, y: 18 * unit))
      down.closeSubpath()
      context.fill(down, with: .color(.primary))
      var up = Path()
      up.move(to: CGPoint(x: 82 * unit, y: 4 * unit))
      up.addLine(to: CGPoint(x: 96 * unit, y: 18 * unit))
      up.addLine(to: CGPoint(x: 18 * unit, y: 96 * unit))
      up.addLine(to: CGPoint(x: 4 * unit, y: 82 * unit))
      up.closeSubpath()
      context.fill(up, with: .color(.primary))
    }
    case "playpause.fill": return { context, size in
      let unit = size.width / 100
      // The mark a Mac's F8 carries: the two states the one key moves between,
      // side by side.
      var play = Path()
      play.move(to: CGPoint(x: 4 * unit, y: 12 * unit))
      play.addLine(to: CGPoint(x: 46 * unit, y: 50 * unit))
      play.addLine(to: CGPoint(x: 4 * unit, y: 88 * unit))
      play.closeSubpath()
      context.fill(play, with: .color(.primary))
      for bar in 0..<2 {
        context.fill(
          Path(CGRect(x: CGFloat(58 + bar * 24) * unit, y: 12 * unit,
                      width: 14 * unit, height: 76 * unit)),
          with: .color(.primary)
        )
      }
    }
    case "play.fill": return { context, size in
      let unit = size.width / 100
      var play = Path()
      play.move(to: CGPoint(x: 12 * unit, y: 8 * unit))
      play.addLine(to: CGPoint(x: 90 * unit, y: 50 * unit))
      play.addLine(to: CGPoint(x: 12 * unit, y: 92 * unit))
      play.closeSubpath()
      context.fill(play, with: .color(.primary))
    }
    case "pause.fill": return { context, size in
      let unit = size.width / 100
      for bar in 0..<2 {
        context.fill(
          Path(CGRect(x: CGFloat(16 + bar * 42) * unit, y: 8 * unit,
                      width: 26 * unit, height: 84 * unit)),
          with: .color(.primary)
        )
      }
    }
    case "stop.fill": return { context, size in
      let unit = size.width / 100
      context.fill(
        Path(CGRect(x: 8 * unit, y: 8 * unit, width: 84 * unit, height: 84 * unit)),
        with: .color(.primary)
      )
    }
    case "backward.fill", "forward.fill": return { context, size in
      let unit = size.width / 100
      // Two triangles, pointing the way the name says.
      let forward = name == "forward.fill"
      for wedge in 0..<2 {
        let lead = CGFloat(wedge) * 50 + (forward ? 0 : 50)
        var triangle = Path()
        triangle.move(to: CGPoint(x: lead * unit, y: 12 * unit))
        triangle.addLine(to: CGPoint(x: (lead + (forward ? 46 : -46)) * unit, y: 50 * unit))
        triangle.addLine(to: CGPoint(x: lead * unit, y: 88 * unit))
        triangle.closeSubpath()
        context.fill(triangle, with: .color(.primary))
      }
    }
    case "eject.fill": return { context, size in
      let unit = size.width / 100
      var wedge = Path()
      wedge.move(to: CGPoint(x: 50 * unit, y: 8 * unit))
      wedge.addLine(to: CGPoint(x: 96 * unit, y: 62 * unit))
      wedge.addLine(to: CGPoint(x: 4 * unit, y: 62 * unit))
      wedge.closeSubpath()
      context.fill(wedge, with: .color(.primary))
      context.fill(
        Path(CGRect(x: 4 * unit, y: 76 * unit, width: 92 * unit, height: 16 * unit)),
        with: .color(.primary)
      )
    }
    case "calendar": return { context, size in
      let unit = size.width / 100
      context.stroke(
        Path(roundedRect: CGRect(x: 4 * unit, y: 12 * unit, width: 92 * unit, height: 84 * unit),
             cornerRadius: 12 * unit),
        with: .color(.primary),
        lineWidth: 2 * unit
      )
      context.fill(
        Path(CGRect(x: 4 * unit, y: 26 * unit, width: 92 * unit, height: 8 * unit)),
        with: .color(.primary)
      )
      for peg in 0..<2 {
        context.fill(
          Path(CGRect(x: CGFloat(26 + peg * 42) * unit, y: 2 * unit,
                      width: 8 * unit, height: 18 * unit)),
          with: .color(.primary)
        )
      }
    }
    case "globe": return { context, size in
      let unit = size.width / 100
      context.stroke(
        Path(ellipseIn: CGRect(x: 4 * unit, y: 4 * unit, width: 92 * unit, height: 92 * unit)),
        with: .color(.primary),
        lineWidth: 2 * unit
      )
      context.stroke(
        Path(roundedRect: CGRect(x: 32 * unit, y: 4 * unit, width: 36 * unit, height: 92 * unit),
             cornerRadius: 18 * unit),
        with: .color(.primary),
        lineWidth: 2 * unit
      )
      context.fill(
        Path(CGRect(x: 6 * unit, y: 47 * unit, width: 88 * unit, height: 6 * unit)),
        with: .color(.primary)
      )
    }
    case "doc.text": return { context, size in
      let unit = size.width / 100
      context.stroke(
        Path(roundedRect: CGRect(x: 16 * unit, y: 2 * unit, width: 68 * unit, height: 96 * unit),
             cornerRadius: 10 * unit),
        with: .color(.primary),
        lineWidth: 2 * unit
      )
      for row in 0..<3 {
        context.fill(
          Path(CGRect(
            x: 30 * unit,
            y: CGFloat(30 + row * 20) * unit,
            width: CGFloat(row == 2 ? 26 : 40) * unit,
            height: 6 * unit
          )),
          with: .color(.primary)
        )
      }
    }
    case "keyboard": return { context, size in
      let unit = size.width / 100
      context.stroke(
        Path(roundedRect: CGRect(x: 2 * unit, y: 20 * unit, width: 96 * unit, height: 60 * unit),
             cornerRadius: 10 * unit),
        with: .color(.primary),
        lineWidth: 2 * unit
      )
      for column in 0..<3 {
        context.fill(
          Path(CGRect(x: CGFloat(16 + column * 28) * unit, y: 36 * unit,
                      width: 14 * unit, height: 10 * unit)),
          with: .color(.primary)
        )
      }
      context.fill(
        Path(CGRect(x: 28 * unit, y: 58 * unit, width: 44 * unit, height: 10 * unit)),
        with: .color(.primary)
      )
    }
    case "person.crop.circle": return { context, size in
      let unit = size.width / 100
      context.stroke(
        Path(ellipseIn: CGRect(x: 4 * unit, y: 4 * unit, width: 92 * unit, height: 92 * unit)),
        with: .color(.primary),
        lineWidth: 2 * unit
      )
      context.fill(
        Path(ellipseIn: CGRect(x: 36 * unit, y: 22 * unit, width: 28 * unit, height: 28 * unit)),
        with: .color(.primary)
      )
      context.fill(
        Path(roundedRect: CGRect(x: 26 * unit, y: 60 * unit, width: 48 * unit, height: 34 * unit),
             cornerRadius: 17 * unit),
        with: .color(.primary)
      )
    }
    default: return nil
    }
  }
}

struct _ImageProxy {
  let subject: Image

  init(_ subject: Image) {
    self.subject = subject
  }

  var source: String {
    subject.source
  }
}
