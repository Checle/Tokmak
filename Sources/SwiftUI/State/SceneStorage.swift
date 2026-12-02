// Copyright 2026 Checle LLC
// Licensed under the Apache License, Version 2.0

import Foundation

private final class SceneStorageRedrawBox {
  var redraw: (() -> Void)?
}

/// Official Apple SwiftUI-compatible `@SceneStorage` property wrapper.
/// Persists scene state through Foundation `UserDefaults(suiteName: "scene")`
/// (Newton flash dotfile `/.scene` on WASI; `window.sessionStorage` on Web;
/// system `UserDefaults` on Apple hosts) so Pico wakes re-render seamlessly.
@propertyWrapper
public struct SceneStorage<Value>: DynamicProperty {
  private static var store: UserDefaults {
    UserDefaults(suiteName: "scene") ?? .standard
  }

  private let key: String
  private let read: (UserDefaults, String) -> Value
  private let write: (UserDefaults, String, Value) -> Void
  private let box = SceneStorageRedrawBox()

  private init(
    key: String,
    read: @escaping (UserDefaults, String) -> Value,
    write: @escaping (UserDefaults, String, Value) -> Void
  ) {
    self.key = key
    self.read = read
    self.write = write
  }

  public var wrappedValue: Value {
    get {
      if let active = _tokmakActiveRedraw() { box.redraw = active }
      return read(Self.store, key)
    }
    nonmutating set {
      if let active = _tokmakActiveRedraw() { box.redraw = active }
      write(Self.store, key, newValue)
      box.redraw?()
    }
  }

  public var projectedValue: Binding<Value> {
    if let active = _tokmakActiveRedraw() { box.redraw = active }
    return Binding(
      get: { self.wrappedValue },
      set: { self.wrappedValue = $0 }
    )
  }
}

public extension SceneStorage {
  init(wrappedValue: Value, _ key: String) where Value == Bool {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) != nil ? store.bool(forKey: k) : wrappedValue },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(wrappedValue: Value, _ key: String) where Value == Int {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) != nil ? store.integer(forKey: k) : wrappedValue },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(wrappedValue: Value, _ key: String) where Value == Double {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) != nil ? store.double(forKey: k) : wrappedValue },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(wrappedValue: Value, _ key: String) where Value == String {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) ?? wrappedValue },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(wrappedValue: Value, _ key: String) where Value == URL {
    self.init(
      key: key,
      read: { store, k in store.url(forKey: k) ?? wrappedValue },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(wrappedValue: Value, _ key: String) where Value == Data {
    self.init(
      key: key,
      read: { store, k in store.data(forKey: k) ?? wrappedValue },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(wrappedValue: Value, _ key: String)
    where Value: RawRepresentable, Value.RawValue == Int
  {
    self.init(
      key: key,
      read: { store, k in
        guard store.string(forKey: k) != nil, let v = Value(rawValue: store.integer(forKey: k)) else {
          return wrappedValue
        }
        return v
      },
      write: { store, k, v in store.set(v.rawValue, forKey: k) }
    )
  }

  init(wrappedValue: Value, _ key: String)
    where Value: RawRepresentable, Value.RawValue == String
  {
    self.init(
      key: key,
      read: { store, k in
        guard let raw = store.string(forKey: k), let v = Value(rawValue: raw) else {
          return wrappedValue
        }
        return v
      },
      write: { store, k, v in store.set(v.rawValue, forKey: k) }
    )
  }

  init(_ key: String) where Value == Bool? {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) != nil ? store.bool(forKey: k) : nil },
      write: { store, k, v in
        if let v { store.set(v, forKey: k) } else { store.removeObject(forKey: k) }
      }
    )
  }

  init(_ key: String) where Value == Int? {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) != nil ? store.integer(forKey: k) : nil },
      write: { store, k, v in
        if let v { store.set(v, forKey: k) } else { store.removeObject(forKey: k) }
      }
    )
  }

  init(_ key: String) where Value == Double? {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) != nil ? store.double(forKey: k) : nil },
      write: { store, k, v in
        if let v { store.set(v, forKey: k) } else { store.removeObject(forKey: k) }
      }
    )
  }

  init(_ key: String) where Value == String? {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(_ key: String) where Value == URL? {
    self.init(
      key: key,
      read: { store, k in store.url(forKey: k) },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init(_ key: String) where Value == Data? {
    self.init(
      key: key,
      read: { store, k in store.data(forKey: k) },
      write: { store, k, v in store.set(v, forKey: k) }
    )
  }

  init<R>(_ key: String)
    where Value == R?, R: RawRepresentable, R.RawValue == Int
  {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k) != nil ? R(rawValue: store.integer(forKey: k)) : nil },
      write: { store, k, v in
        if let v { store.set(v.rawValue, forKey: k) } else { store.removeObject(forKey: k) }
      }
    )
  }

  init<R>(_ key: String)
    where Value == R?, R: RawRepresentable, R.RawValue == String
  {
    self.init(
      key: key,
      read: { store, k in store.string(forKey: k).flatMap(R.init(rawValue:)) },
      write: { store, k, v in store.set(v?.rawValue, forKey: k) }
    )
  }
}
