// Copyright 2020-2021 Tokamak contributors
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
//  Created by Carson Katri on 7/19/20.
//

 #if hasFeature(Embedded)
public struct _AnyApp: App {
  public init<A: App>(_ app: A) {}

  @_spi(Tokmak)
  public var body: Never {
    neverScene("_AnyApp")
  }

  @_spi(Tokmak)
  public init() {
    fatalError("`_AnyApp` cannot be initialized without an underlying `App` type.")
  }

  @_spi(Tokmak)
  public static func _launch(_ app: Self, with configuration: _AppConfiguration) {
    fatalError("`_AnyApp` cannot be launched in embedded builds.")
  }

  @_spi(Tokmak)
  public static func _setTitle(_ title: String) {
    fatalError("`title` cannot be set for `_AnyApp` in embedded builds.")
  }

  public static var _configuration: _AppConfiguration {
    fatalError("`configuration` cannot be set for `_AnyApp` in embedded builds.")
  }
}
#else
public struct _AnyApp: App {
  var app: Any
  let type: Any.Type
  let bodyClosure: (Any) -> _AnyScene
  let bodyType: Any.Type

  public init<A: App>(_ app: A) {
    self.app = app
    type = A.self
    // swiftlint:disable:next force_cast
    bodyClosure = { _AnyScene(($0 as! A).body) }
    bodyType = A.Body.self
  }

  @_spi(Tokmak)
  public var body: Never {
    neverScene("_AnyApp")
  }

  @_spi(Tokmak)
  public init() {
    fatalError("`_AnyApp` cannot be initialized without an underlying `App` type.")
  }

  @_spi(Tokmak)
  public static func _launch(_ app: Self, with configuration: _AppConfiguration) {
    fatalError("`_AnyApp` cannot be launched. Access underlying `app` value.")
  }

  @_spi(Tokmak)
  public static func _setTitle(_ title: String) {
    fatalError("`title` cannot be set for `AnyApp`. Access underlying `app` value.")
  }

  public static var _configuration: _AppConfiguration {
    fatalError("`configuration` cannot be set for `AnyApp`. Access underlying `app` value.")
  }
}
#endif
