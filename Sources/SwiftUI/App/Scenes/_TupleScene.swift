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

public struct _TupleScene<T>: Scene {
  public let scenes: T
  private let makeScenes: (inout _ViewContext) -> Void

  public init(_ scenes: T, makeScenes: @escaping (inout _ViewContext) -> Void) {
    self.scenes = scenes
    self.makeScenes = makeScenes
  }

  public var body: Never {
    neverScene("_TupleScene")
  }

  public func _makeScene(_ context: inout _ViewContext) {
    makeScenes(&context)
  }
}

extension _TupleScene: ParentScene {
  public var children: [_AnyScene] { [] }
}
