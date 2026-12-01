// Copyright 2026 Checle LLC
// Licensed under the Apache License, Version 2.0

public struct _AlertView<Content: View, Actions: View, Message: View>: View {
  public let content: Content
  public let isPresented: Binding<Bool>
  public let title: Text
  public let actions: Actions
  public let message: Message

  public var body: Content { content }

  public func _makeView(_ context: inout _ViewContext) {
    context.visit(content)
    if isPresented.wrappedValue {
      context.alert(dismiss, title: title, actions: actions, message: message)
    }
  }

  public func dismiss() { isPresented.wrappedValue = false }
}

public extension View {
  func alert<S: StringProtocol, Actions: View, Message: View>(
    _ title: S,
    isPresented: Binding<Bool>,
    @ViewBuilder actions: () -> Actions,
    @ViewBuilder message: () -> Message
  ) -> some View {
    _AlertView(content: self, isPresented: isPresented, title: Text(title),
               actions: actions(), message: message())
  }

  func alert<Actions: View, Message: View>(
    _ title: Text,
    isPresented: Binding<Bool>,
    @ViewBuilder actions: () -> Actions,
    @ViewBuilder message: () -> Message
  ) -> some View {
    _AlertView(content: self, isPresented: isPresented, title: title,
               actions: actions(), message: message())
  }

  func alert<S: StringProtocol, Actions: View>(
    _ title: S,
    isPresented: Binding<Bool>,
    @ViewBuilder actions: () -> Actions
  ) -> some View {
    alert(title, isPresented: isPresented, actions: actions, message: { EmptyView() })
  }

  func alert<Actions: View>(
    _ title: Text,
    isPresented: Binding<Bool>,
    @ViewBuilder actions: () -> Actions
  ) -> some View {
    alert(title, isPresented: isPresented, actions: actions, message: { EmptyView() })
  }
}
