import Foundation

/// Pigeon `KeychainVaultHostApi` adapter backed by [KeychainStore].
final class KeychainVault: KeychainVaultHostApi {
  private let store: KeychainStore

  init(service: String = "app.subtrack.credential_vault") {
    self.store = KeychainStore(service: service)
  }

  private func toPigeonError(_ error: KeychainStoreError) -> PigeonError {
    switch error {
    case .unavailable(let status, let operation):
      return PigeonError(
        code: "keychainUnavailable",
        message: "Keychain unavailable during \(operation) (OSStatus \(status))",
        details: nil
      )
    case .failed(let status, let operation):
      return PigeonError(
        code: "keychainError",
        message: "Keychain \(operation) failed (OSStatus \(status))",
        details: nil
      )
    case .invalidArgument(let message):
      return PigeonError(code: "invalidArgument", message: message, details: nil)
    case .invalidUtf8:
      return PigeonError(
        code: "keychainError",
        message: "Keychain read returned invalid UTF-8 payload",
        details: nil
      )
    }
  }

  func isAvailable() async throws -> Bool {
    store.isAvailable()
  }

  func readSecret(key: String) async throws -> String? {
    do {
      return try store.readSecret(key: key)
    } catch let error as KeychainStoreError {
      throw toPigeonError(error)
    }
  }

  func writeSecret(key: String, value: String) async throws {
    do {
      try store.writeSecret(key: key, value: value)
    } catch let error as KeychainStoreError {
      throw toPigeonError(error)
    }
  }

  func deleteSecret(key: String) async throws {
    do {
      try store.deleteSecret(key: key)
    } catch let error as KeychainStoreError {
      throw toPigeonError(error)
    }
  }

  func deleteAllSecrets() async throws {
    do {
      try store.deleteAllSecrets()
    } catch let error as KeychainStoreError {
      throw toPigeonError(error)
    }
  }
}
