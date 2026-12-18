import Foundation
import Security

/// Device-only Keychain storage backed by Darwin Security.framework.
///
/// Every item uses `kSecClassGenericPassword`,
/// `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, and
/// `kSecAttrSynchronizable = false` (plus `kSecUseDataProtectionKeychain = true`
/// on macOS so `WhenUnlockedThisDeviceOnly` is strictly enforced).
///
/// Never falls back to plaintext storage and never includes secret values in
/// error messages.
final class KeychainVault: KeychainVaultHostApi {
  private let service: String

  init(service: String = "app.subtrack.credential_vault") {
    self.service = service
  }

  private func baseQuery(account: String? = nil) -> [String: Any] {
    var query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrSynchronizable as String: kCFBooleanFalse as Any,
    ]
    if let account {
      query[kSecAttrAccount as String] = account
    }
    #if os(macOS)
      query[kSecUseDataProtectionKeychain as String] = kCFBooleanTrue
    #endif
    return query
  }

  private func mapError(_ status: OSStatus, operation: String) -> PigeonError {
    if status == errSecMissingEntitlement || status == errSecNotAvailable
      || status == errSecInteractionNotAllowed
    {
      return PigeonError(
        code: "keychainUnavailable",
        message: "Keychain unavailable during \(operation) (OSStatus \(status))",
        details: nil
      )
    }
    return PigeonError(
      code: "keychainError",
      message: "Keychain \(operation) failed (OSStatus \(status))",
      details: nil
    )
  }

  func isAvailable() async throws -> Bool {
    var query = baseQuery(account: "__subtrack_keychain_probe__")
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    query[kSecReturnAttributes as String] = kCFBooleanFalse
    let status = SecItemCopyMatching(query as CFDictionary, nil)
    return status == errSecSuccess || status == errSecItemNotFound
  }

  func readSecret(key: String) async throws -> String? {
    var query = baseQuery(account: key)
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    query[kSecReturnData as String] = kCFBooleanTrue

    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecItemNotFound {
      return nil
    }
    guard status == errSecSuccess else {
      throw mapError(status, operation: "read")
    }
    guard let data = item as? Data, let value = String(data: data, encoding: .utf8) else {
      throw PigeonError(
        code: "keychainError",
        message: "Keychain read returned invalid UTF-8 payload",
        details: nil
      )
    }
    return value
  }

  func writeSecret(key: String, value: String) async throws {
    guard let data = value.data(using: .utf8) else {
      throw PigeonError(
        code: "invalidArgument",
        message: "Could not encode secret as UTF-8",
        details: nil
      )
    }
    let query = baseQuery(account: key)
    let updateAttributes: [String: Any] = [
      kSecValueData as String: data,
      kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
    ]
    let updateStatus = SecItemUpdate(query as CFDictionary, updateAttributes as CFDictionary)
    if updateStatus == errSecSuccess {
      return
    }
    if updateStatus != errSecItemNotFound {
      throw mapError(updateStatus, operation: "update")
    }

    var addQuery = query
    addQuery[kSecValueData as String] = data
    addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
    guard addStatus == errSecSuccess else {
      throw mapError(addStatus, operation: "add")
    }
  }

  func deleteSecret(key: String) async throws {
    let query = baseQuery(account: key)
    let status = SecItemDelete(query as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw mapError(status, operation: "delete")
    }
  }

  func deleteAllSecrets() async throws {
    let query = baseQuery()
    let status = SecItemDelete(query as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw mapError(status, operation: "deleteAll")
    }
  }
}
