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

public struct _FullScreenCoverView<Content: View, CoverContent: View>: View {
  public let content: Content
  public let isPresented: Binding<Bool>
  public let onDismiss: (() -> Void)?
  public let coverContent: () -> CoverContent

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.visit(content)
    if isPresented.wrappedValue {
      context.cover(coverContent())
    }
  }

  public func dismiss() {
    isPresented.wrappedValue = false
    onDismiss?()
  }
}

public extension View {
  func fullScreenCover<CoverContent: View>(
    isPresented: Binding<Bool>,
    onDismiss: (() -> Void)? = nil,
    @ViewBuilder content: @escaping () -> CoverContent
  ) -> some View {
    _FullScreenCoverView(
      content: self,
      isPresented: isPresented,
      onDismiss: onDismiss,
      coverContent: content
    )
  }
}
