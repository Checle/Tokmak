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
//
//  Created by Carson Katri on 7/16/20.
//

@preconcurrency @MainActor public protocol Scene {
  associatedtype Body: Scene

  var body: Self.Body { get }
  func _makeScene(_ context: inout _ViewContext)

}

public extension Scene {
  func _makeScene(_ context: inout _ViewContext) {
    body._makeScene(&context)
  }

}

@MainActor protocol TitledScene {
  var title: Text? { get }
}

@MainActor protocol ParentScene {
  var children: [_AnyScene] { get }
}

@MainActor protocol GroupScene: ParentScene {}

@MainActor public protocol SceneDeferredToRenderer {
  var deferredBody: AnyView { get }
}

extension Never: Scene {
  public func _makeScene(_ context: inout _ViewContext) {}
}

/// Calls `fatalError` with an explanation that a given `type` is a primitive `Scene`
public func neverScene(_ type: String) -> Never {
  fatalError("\(type) is a primitive `Scene`, you're not supposed to access its `body`.")
}
