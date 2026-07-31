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

/// The orientation of the interface from the user's perspective, declared
/// through `previewInterfaceOrientation`.
public struct InterfaceOrientation: CaseIterable, Identifiable, Equatable, Sendable {
  public static let portrait = InterfaceOrientation("portrait")
  public static let portraitUpsideDown = InterfaceOrientation("portraitUpsideDown")
  public static let landscapeLeft = InterfaceOrientation("landscapeLeft")
  public static let landscapeRight = InterfaceOrientation("landscapeRight")

  public static var allCases: [InterfaceOrientation] {
    [.portrait, .portraitUpsideDown, .landscapeLeft, .landscapeRight]
  }

  public let id: String

  private init(_ id: String) {
    self.id = id
  }
}
