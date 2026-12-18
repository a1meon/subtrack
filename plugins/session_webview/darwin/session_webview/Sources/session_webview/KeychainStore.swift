import Foundation
import Security

/// Errors thrown by [KeychainStore]. Never includes secret values.
enum KeychainStoreError: Error {
  case unavailable(OSStatus, operation: String)
  case failed(OSStatus, operation: String)
  case invalidArgument(String)
  case invalidUtf8
}

/// Device-only Keychain storage backed by Darwin Security.framework.
///
/// - On iOS, every item uses `kSecClassGenericPassword`,
///   `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, and
///   `kSecAttrSynchronizable = false`.
/// - On macOS, probes the Data Protection Keychain first; if the binary lacks
///   paid signing / `keychain-access-groups` (`errSecMissingEntitlement`,
///   `-34018`), caches fallback to the standard macOS system login Keychain
///   with `kSecAttrSynchronizable = false` (still OS Keychain, never
///   plaintext files).
///
/// Never falls back to plaintext storage and never includes secret values in
/// error messages.
final class KeychainStore {
  private let service: String
  #if os(macOS)
    private let lock = NSLock()
    private var cachedUseDataProtection: Bool?
  #endif

  init(service: String = "app.subtrack.credential_vault") {
    self.service = service
  }

  #if os(macOS)
    /// Whether this macOS process is currently using the Data Protection
    /// Keychain (`true`) or fell back to the standard macOS login Keychain
    /// (`false`) due to `-34018` (`errSecMissingEntitlement`).
    var usesDataProtectionKeychain: Bool {
      resolveUseDataProtection()
    }

    private func cacheUseDataProtection(_ value: Bool) {
      lock.lock()
      cachedUseDataProtection = value
      lock.unlock()
    }

    private func resolveUseDataProtection() -> Bool {
      lock.lock()
      if let cached = cachedUseDataProtection {
        lock.unlock()
        return cached
      }
      lock.unlock()

      // Note: On some macOS versions, `SecItemCopyMatching` on an unsigned
      // binary returns `errSecItemNotFound` before checking write
      // entitlements, while `SecItemAdd`/`SecItemUpdate` fails with
      // `errSecMissingEntitlement` (-34018). Probing with a transient add +
      // delete under Data Protection Keychain detects -34018 reliably on first
      // access without ever mutating real credentials.
      let probeAccount = "__subtrack_dp_probe__"
      let probeQuery: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service,
        kSecAttrAccount as String: probeAccount,
        kSecAttrSynchronizable as String: kCFBooleanFalse as Any,
        kSecUseDataProtectionKeychain as String: kCFBooleanTrue as Any,
      ]
      var addProbe = probeQuery
      addProbe[kSecValueData as String] = Data([0x01])
      addProbe[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

      let status = SecItemAdd(addProbe as CFDictionary, nil)
      if status == errSecSuccess || status == errSecDuplicateItem {
        _ = SecItemDelete(probeQuery as CFDictionary)
        cacheUseDataProtection(true)
        return true
      }
      if status == errSecMissingEntitlement {
        cacheUseDataProtection(false)
        return false
      }
      // Transient or locked-keychain error: do not cache a fallback mode.
      return true
    }
  #endif

  private func baseQuery(account: String? = nil, useDataProtection: Bool) -> [String: Any] {
    var query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrSynchronizable as String: kCFBooleanFalse as Any,
    ]
    if let account {
      query[kSecAttrAccount as String] = account
    }
    #if os(macOS)
      if useDataProtection {
        query[kSecUseDataProtectionKeychain as String] = kCFBooleanTrue
      }
    #endif
    return query
  }

  private func activeUseDataProtection() -> Bool {
    #if os(macOS)
      return resolveUseDataProtection()
    #else
      return true
    #endif
  }

  private func mapError(_ status: OSStatus, operation: String) -> KeychainStoreError {
    if status == errSecMissingEntitlement || status == errSecNotAvailable
      || status == errSecInteractionNotAllowed
    {
      return .unavailable(status, operation: operation)
    }
    return .failed(status, operation: operation)
  }

  func isAvailable() -> Bool {
    let useDP = activeUseDataProtection()
    var query = baseQuery(account: "__subtrack_keychain_probe__", useDataProtection: useDP)
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    query[kSecReturnAttributes as String] = kCFBooleanFalse
    let status = SecItemCopyMatching(query as CFDictionary, nil)
    #if os(macOS)
      if useDP && status == errSecMissingEntitlement {
        cacheUseDataProtection(false)
        var fallbackQuery = baseQuery(
          account: "__subtrack_keychain_probe__",
          useDataProtection: false
        )
        fallbackQuery[kSecMatchLimit as String] = kSecMatchLimitOne
        fallbackQuery[kSecReturnAttributes as String] = kCFBooleanFalse
        let fallbackStatus = SecItemCopyMatching(fallbackQuery as CFDictionary, nil)
        return fallbackStatus == errSecSuccess || fallbackStatus == errSecItemNotFound
      }
    #endif
    return status == errSecSuccess || status == errSecItemNotFound
  }

  func readSecret(key: String) throws -> String? {
    try readSecret(key: key, useDP: activeUseDataProtection())
  }

  private func readSecret(key: String, useDP: Bool) throws -> String? {
    var query = baseQuery(account: key, useDataProtection: useDP)
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    query[kSecReturnData as String] = kCFBooleanTrue

    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    #if os(macOS)
      if useDP && status == errSecMissingEntitlement {
        cacheUseDataProtection(false)
        return try readSecret(key: key, useDP: false)
      }
    #endif
    if status == errSecItemNotFound {
      return nil
    }
    guard status == errSecSuccess else {
      throw mapError(status, operation: "read")
    }
    guard let data = item as? Data, let value = String(data: data, encoding: .utf8) else {
      throw KeychainStoreError.invalidUtf8
    }
    return value
  }

  func writeSecret(key: String, value: String) throws {
    guard let data = value.data(using: .utf8) else {
      throw KeychainStoreError.invalidArgument("Could not encode secret as UTF-8")
    }
    try writeSecretData(key: key, data: data, useDP: activeUseDataProtection())
  }

  private func writeSecretData(key: String, data: Data, useDP: Bool) throws {
    let query = baseQuery(account: key, useDataProtection: useDP)

    var updateAttributes: [String: Any] = [
      kSecValueData as String: data,
    ]
    if useDP {
      updateAttributes[kSecAttrAccessible as String] =
        kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    }
    let updateStatus = SecItemUpdate(query as CFDictionary, updateAttributes as CFDictionary)
    #if os(macOS)
      if useDP && updateStatus == errSecMissingEntitlement {
        cacheUseDataProtection(false)
        try writeSecretData(key: key, data: data, useDP: false)
        return
      }
    #endif
    if updateStatus == errSecSuccess {
      return
    }
    if updateStatus != errSecItemNotFound {
      throw mapError(updateStatus, operation: "update")
    }

    var addQuery = query
    addQuery[kSecValueData as String] = data
    if useDP {
      addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    }
    let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
    #if os(macOS)
      if useDP && addStatus == errSecMissingEntitlement {
        cacheUseDataProtection(false)
        try writeSecretData(key: key, data: data, useDP: false)
        return
      }
    #endif
    guard addStatus == errSecSuccess else {
      throw mapError(addStatus, operation: "add")
    }
  }

  func deleteSecret(key: String) throws {
    try deleteSecret(key: key, useDP: activeUseDataProtection())
  }

  private func deleteSecret(key: String, useDP: Bool) throws {
    let query = baseQuery(account: key, useDataProtection: useDP)
    let status = SecItemDelete(query as CFDictionary)
    #if os(macOS)
      if useDP && status == errSecMissingEntitlement {
        cacheUseDataProtection(false)
        try deleteSecret(key: key, useDP: false)
        return
      }
    #endif
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw mapError(status, operation: "delete")
    }
  }

  func deleteAllSecrets() throws {
    try deleteAllSecrets(useDP: activeUseDataProtection())
  }

  private func deleteAllSecrets(useDP: Bool) throws {
    let query = baseQuery(useDataProtection: useDP)
    #if os(macOS)
      if !useDP {
        // Legacy file-based macOS Keychain deletes one item per SecItemDelete
        // call; loop until all items for this service are removed.
        for _ in 0..<10_000 {
          let status = SecItemDelete(query as CFDictionary)
          if status == errSecItemNotFound {
            return
          }
          guard status == errSecSuccess else {
            throw mapError(status, operation: "deleteAll")
          }
        }
        return
      }
    #endif
    let status = SecItemDelete(query as CFDictionary)
    #if os(macOS)
      if useDP && status == errSecMissingEntitlement {
        cacheUseDataProtection(false)
        try deleteAllSecrets(useDP: false)
        return
      }
    #endif
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw mapError(status, operation: "deleteAll")
    }
  }
}
