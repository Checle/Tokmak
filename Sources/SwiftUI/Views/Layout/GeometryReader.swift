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

/// What a `GeometryReader` tells its content about the space it was given.
///
/// SwiftUI's proxy also answers for safe areas, coordinate spaces and anchors.
/// This one answers for the size, which is what a view needs to decide how much
/// of itself there is room for.
public struct GeometryProxy {
  public let size: CGSize
}

/// A view that is told how much space it was offered, and decides what it holds
/// from that.
///
/// It takes all the space it is offered, as SwiftUI's does. A backend that lays
/// nothing out offers nothing, and the content is built for a size of zero —
/// which is the right answer for a renderer with no geometry, such as static
/// HTML.
public struct GeometryReader<Content: View>: View {
  public let content: (GeometryProxy) -> Content

  public init(@ViewBuilder content: @escaping (GeometryProxy) -> Content) {
    self.content = content
  }

  public var body: Never {
    neverBody("GeometryReader")
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.geometry(content)
  }
}
