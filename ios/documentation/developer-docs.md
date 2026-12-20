### MagicBloxSwift Developer Documentation

For developers and maintainers of the `MagicBloxSwift` library.

## Layout

- `ios/MagicBloxSwift` - the library sources
- `ios/Example` - the example app (CocoaPods, installs the library from this checkout)
- `Package.swift`, `MagicBloxSwift.podspec` - at the repository root, because Swift
  Package Manager and CocoaPods only look there

## Developing

Open the repository root in Xcode to work on the library as a Swift package, or
run `pod install` in `ios/Example` and open its workspace to work on it together
with the example app.

When you add a Swift file, nothing else needs updating for Swift Package Manager
or CocoaPods; both pick up every `.swift` file under `ios/MagicBloxSwift`.

## Releasing

After your changes are merged to `main`, from the repository root:

    ios/scripts/release.sh 1.40.0

This sets the version in the podspec, commits, tags `1.40.0` and pushes. Use
`--dry-run` to see the steps first. Tags must be full `major.minor.patch`
versions; Swift Package Manager ignores anything else.
