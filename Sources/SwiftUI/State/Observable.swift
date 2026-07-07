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

#if canImport(Observation)
@_exported import Observation
#else
public protocol Observable: AnyObject {}

@attached(member, names: arbitrary)
@attached(memberAttribute)
@attached(extension, conformances: Observable)
public macro Observable() = #externalMacro(module: "ObservationMacros", type: "ObservableMacro")

public func withObservationTracking<T>(
  _ apply: () -> T,
  onChange: @escaping () -> Void
) -> T {
  _ = onChange
  return apply()
}

public struct ObservationRegistrar: Sendable {
  public init() {}
  
  public func access<O: Observable, T>(_ subject: O, keyPath: KeyPath<O, T>) {}
  
  public func withMutation<O: Observable, T, MutationResult>(
    of subject: O,
    keyPath: KeyPath<O, T>,
    _ mutation: () -> MutationResult
  ) -> MutationResult {
    mutation()
  }
}
#endif

@propertyWrapper
@dynamicMemberLookup
public struct Bindable<Value>: DynamicProperty {
  public let wrappedValue: Value

  public init(wrappedValue: Value) {
    self.wrappedValue = wrappedValue
  }

  public init(_ wrappedValue: Value) {
    self.wrappedValue = wrappedValue
  }

  public var projectedValue: Bindable<Value> {
    self
  }

  public subscript<Subject>(
    dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>
  ) -> Binding<Subject> {
    Binding(
      get: { self.wrappedValue[keyPath: keyPath] },
      set: { self.wrappedValue[keyPath: keyPath] = $0 }
    )
  }
}
