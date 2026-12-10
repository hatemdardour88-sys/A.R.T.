# Security Policy

## Credential & Secret Handling

- Never commit `Configuration/Secrets.xcconfig`, API keys, signing certificates, or provisioning profiles.
- User-provided API keys entered in Settings are stored in the iOS Keychain (`KeychainHelper.swift`) with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`.
- Unsigned CI builds explicitly disable code signing (`CODE_SIGNING_ALLOWED=NO`).

## Reporting a Vulnerability

If you discover a security or privacy issue in A.R.T., please open a private security advisory in your repository host or contact the maintainer directly before public disclosure. Include steps to reproduce and affected file paths.
