# MagicBlox SDK

Everything an app developer needs to show MagicBlox books in an app:

| Folder | What it is |
|---|---|
| [`ios`](ios) | The reader for iOS (Swift). |
| [`android`](android) | The reader for Android (Kotlin). |
| [`react-native`](react-native) | The reader for React Native, on top of the two above. |
| [`worker`](worker) | A Cloudflare Worker template that sits between your app and MagicBlox, so no MagicBlox credential or token is on the device. |

**New here? Start with [GETTING_STARTED.md](GETTING_STARTED.md).** One command
builds and launches a working starter app:

```sh
./run.sh ios                  # or: android, react-native ios, react-native android
```

The readers work with the MagicBlox [API](https://api.magicblox.com/v1/docs/).

## Install

**iOS, Swift Package Manager.** In Xcode choose File > Add Package Dependencies and paste:

```
https://github.com/magicbloxsoftware/magicblox-sdk
```

**iOS, CocoaPods.**

```ruby
pod 'MagicBloxSwift', :git => 'https://github.com/magicbloxsoftware/magicblox-sdk.git', :tag => '1.40.0'
```

**Android.**

```groovy
implementation 'io.github.magicbloxsoftware:magicbloxreader:2.0.0'
```

**React Native.**

```sh
npm install react-native-magicblox-reader
```

Details and usage: [iOS](ios/README.md), [Android](android/README.md),
[React Native](react-native/README.md).

## How an app reaches MagicBlox

The recommended setup puts the [`worker`](worker) between your app and
MagicBlox:

1. Your app asks the Worker for a session token (`POST /token`). The Worker
   decides who gets one, and the token lasts 30 minutes.
2. The reader loads books through the Worker (`GET /book`), which fetches them
   from MagicBlox and passes them on unchanged. `/categories` works the same
   way for your own screens.

The Worker reads MagicBlox through
[RapidAPI](https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox) by default,
with your RapidAPI key, or from the MagicBlox API directly, with an `appId`
and `secretKey`. One Worker setting, `ENDPOINT`, chooses between `rapidapi`
and `direct`; the app is the same either way.

Your RapidAPI key, or your `appId`, `secretKey` and MagicBlox access token,
stay in the Worker. Nothing that could be taken out of the app works against MagicBlox.
Give the reader the Worker's address and it does both steps itself.

If you would rather not use a Worker, the readers also accept a MagicBlox
access token that your own backend obtained, and then call MagicBlox directly.
Never put the `secretKey` in the app.

## Repository layout

```
Package.swift            iOS: Swift Package Manager manifest (must be at the root)
MagicBloxSwift.podspec   iOS: CocoaPods spec (must be at the root)
run.sh                   Builds and launches the starter apps (see GETTING_STARTED.md)
ios/                     iOS sources, example app, release script
android/                 Android library, sample app, release script
react-native/            React Native package and starter app
worker/                  Cloudflare Worker template
```

Releases are tagged per platform: `1.40.0` for iOS (Swift Package Manager only
reads tags of that shape) and `android-2.0.0` for Android. See
[`ios/README.md`](ios/README.md#releasing) and
[`android/README.md`](android/README.md#releasing-a-new-version-to-maven-central).

## License

The readers are covered by the Superdad Apps, LLC Reader License in
[`LICENSE.md`](LICENSE.md). The Worker template is MIT licensed, see
[`worker/LICENSE`](worker/LICENSE). The Android reader includes third-party
code under the Apache License 2.0, see
[`android/third_party`](android/third_party/README.md).
