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

public struct _SheetView<Content: View, SheetContent: View>: View {
  public let content: Content
  public let isPresented: Binding<Bool>
  public let onDismiss: (() -> Void)?
  public let sheetContent: () -> SheetContent

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.visit(content)
    if isPresented.wrappedValue {
      context.sheet(dismiss, content: sheetContent())
    }
  }

  public func dismiss() {
    isPresented.wrappedValue = false
    onDismiss?()
  }
}

public struct _ItemSheetView<Content: View, Item: Identifiable, SheetContent: View>: View {
  public let content: Content
  public let item: Binding<Item?>
  public let onDismiss: (() -> Void)?
  public let sheetContent: (Item) -> SheetContent

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.visit(content)
    if let item = item.wrappedValue {
      context.sheet(dismiss, content: sheetContent(item))
    }
  }

  public func dismiss() {
    item.wrappedValue = nil
    onDismiss?()
  }
}

public extension View {
  func sheet<SheetContent: View>(
    isPresented: Binding<Bool>,
    onDismiss: (() -> Void)? = nil,
    @ViewBuilder content: @escaping () -> SheetContent
  ) -> some View {
    _SheetView(
      content: self,
      isPresented: isPresented,
      onDismiss: onDismiss,
      sheetContent: content
    )
  }

  func sheet<Item: Identifiable, SheetContent: View>(
    item: Binding<Item?>,
    onDismiss: (() -> Void)? = nil,
    @ViewBuilder content: @escaping (Item) -> SheetContent
  ) -> some View {
    _ItemSheetView(
      content: self,
      item: item,
      onDismiss: onDismiss,
      sheetContent: content
    )
  }
}
