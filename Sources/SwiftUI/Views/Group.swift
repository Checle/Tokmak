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

/// A structural container that groups child views without creating a renderer node.
public struct Group<Content: View>: _PrimitiveView {
  public let content: Content

  public init(@ViewBuilder content: () -> Content) {
    self.content = content()
  }

  public var body: Never {
    neverBody("Group")
  }

  public func _makeView(_ context: inout _ViewContext) {
    context.visit(content)
  }

}

extension Group: GroupView {
  public var children: [AnyView] {
    [AnyView(content)]
  }
}
