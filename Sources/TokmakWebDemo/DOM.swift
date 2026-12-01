import SwiftUI
import TokmakStaticHTML

@MainActor private let renderer = HTMLRenderer()
@MainActor private var html: [UInt8] = [0]

@MainActor public func mount<V: View>(_ view: V) {
  update(renderer.render(view))
}

@_cdecl("tokmak_event")
@MainActor public func tokmakEvent(_ action: Int32) {
  if let rendered = renderer.perform(action: Int(action)) {
    update(rendered)
  }
}

@MainActor private var inputBuffer: UnsafeMutablePointer<UInt8>?

@_cdecl("tokmak_allocate_buffer")
@MainActor public func tokmakAllocateBuffer(_ length: Int32) -> UnsafeMutablePointer<UInt8> {
  if let inputBuffer {
    inputBuffer.deallocate()
  }
  let count = Int(length) + 1
  let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: count)
  buffer.initialize(repeating: 0, count: count)
  inputBuffer = buffer
  return buffer
}

@_cdecl("tokmak_text_event")
@MainActor public func tokmakTextEvent(_ action: Int32) {
  guard let inputBuffer else { return }
  let value = String(cString: inputBuffer)
  if let rendered = renderer.performText(action: Int(action), value: value) {
    update(rendered)
  }
}

@_cdecl("tokmak_html")
@MainActor public func tokmakHTML() -> UnsafePointer<UInt8> {
  html.withUnsafeBufferPointer { $0.baseAddress! }
}

@_cdecl("tokmak_html_length")
@MainActor public func tokmakHTMLLength() -> Int32 {
  Int32(html.count - 1)
}

@MainActor private func update(_ rendered: String) {
  html = Array(rendered.utf8)
  html.append(0)
}
