# Stubs

Turn any photo into an Apple Wallet pass you keep as a souvenir: full-bleed poster artwork (iOS 27 `posterGeneric`,
with a classic `generic` fallback), no barcode.

- Pick a photo; the date and place fill in from its metadata.
- Drag and pinch to frame it, pick a finish (Film, Mono, Dream, Duotone, Faded, Neon), add a title, place and a line on the back.
- Add to Apple Wallet, or share the .pkpass.

## Signing
Wallet only accepts passes signed with a **Pass Type ID certificate** from a paid Apple Developer account.
Stubs signs on the phone (hand-written CMS signature, tested against OpenSSL on every build). Two ways in, both in Settings:
1. Import a Pass Type ID `.p12` and its password.
2. Make a request file in Stubs, upload it at developer.apple.com (Certificates → Pass Type ID Certificate), import the `pass.cer` you get back. The key never leaves the phone.

App-signing certificates (Apple Distribution/Development) can't sign passes; Stubs says so if you import one.

## Install
`https://github.com/jm2kool/lifeos-ios/releases/download/stubs-latest/Stubs.ipa` → LiveContainer.
