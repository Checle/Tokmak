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

#if !hasFeature(Embedded)
import Foundation
#endif

/// A picture that is somewhere else.
///
/// `Image` is for what is already in hand — a name, a symbol, pixels. A picture
/// at a URL is `AsyncImage`, and that is all this declares: **where** it is.
/// Fetching it and painting it belong to the renderer that is plugged in from
/// outside, exactly as the drawing of everything else does; a view framework
/// has no business owning a network or a decoder.
///
/// Each renderer answers it with what suits it: HTML writes an `<img>` and lets
/// the browser do the work, and a device renderer requests the bytes and paints
/// the pixels itself.
public struct AsyncImage: _PrimitiveView, Equatable {
  public let url: URL?

  public init(url: URL?) {
    self.url = url
  }

  public var body: Never {
    neverBody("AsyncImage")
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.asyncImage(self)
  }
}
