# What changed when the three repos were combined

This repository was assembled from `magicblox-swift-ios`, `magicblox-android`
and `magicblox-template-api-worker`. It starts with a fresh git history. A
React Native package, starter apps and `run.sh` were added afterwards.

## Before the first push

1. **Rotate the MagicBlox API credentials.** The old iOS repo had the dev and
   production `appId` and `secretKey` in `Model/API.swift`. They are not in this
   repository, but they are in the old repo's history and in every app built
   with the old library, so they should be replaced on the API side.
2. **Let CI do the first build.** Neither the iOS nor the Android code could be
   compiled where this repository was put together. `.github/workflows/ci.yml`
   builds all three projects on the first push. Expect to fix a few things,
   mostly on Android, where the changes are largest.
3. **Test both readers on a device** before releasing: open a book, zoom, swipe
   between pages, rotate, and load a book through the Worker.
4. **Release in this order**, because each step is what the next one installs:
   the iOS tag (`ios/scripts/release.sh`), the Android reader on Maven Central
   (`android/scripts/release.sh`), then `react-native` on npm (`npm publish`
   in that folder). Until then the "add the reader to your own app" parts of
   `GETTING_STARTED.md` cannot be followed; the starter apps and `run.sh` work
   from a clone straight away.

## iOS

- Installable with Swift Package Manager (`Package.swift` at the root) and with
  CocoaPods straight from git. Sources moved to `ios/MagicBloxSwift`.
- New: `MBBookReaderViewController(nid:workerURL:workerToken:tokenRequestHeaders:option:)`
  loads the book through a MagicBlox Worker: session token from `/token`, book
  from `/book`, one automatic re-authentication when the token is rejected.
- `devMode` is now `public`. The readme always documented it, but it was
  internal and could not be set from an app.
- Removed the unused `getSearchToken` function and the credentials in it.
- Icons load under both Swift Package Manager and CocoaPods.
- Dependencies: SDWebImage 5.21 or newer 5.x (was pinned to 5.4.x),
  TinyConstraints 4.0.x.
- The podspec license now points at `LICENSE.md` (it said MIT).
- Per-user Xcode files (`xcuserdata`) and the stale `Podfile.lock` were dropped.

## Android

- Published to Maven Central as `io.github.magicbloxsoftware:magicbloxreader`
  instead of GitHub Packages; customers need no token and no extra repository.
- New: `withWorkerUrl(url)`, `withWorkerToken(token)` and
  `withTokenRequestHeader(name, value)` on `MagicBloxReaderConfig.Builder` load
  the book through a MagicBlox Worker, with one automatic re-authentication
  when the session token is rejected.
- Build tooling: Gradle 8.14.3, Android Gradle Plugin 8.13.2, Kotlin 2.2.21,
  compile SDK 36, JDK 17. (Was Gradle 6.5, plugin 4.1, Kotlin 1.4, SDK 30.)
  The plugin 9.x line was not used: it changes the build DSL and how Kotlin is
  applied, which is too much to change without being able to compile.
- Libraries updated: AndroidX core 1.15.0, appcompat 1.7.0, constraintlayout
  2.2.0, lifecycle 2.8.7, coroutines 1.9.0, Retrofit 2.11.0, OkHttp 4.12.0,
  Gson 2.11.0, Picasso 2.8. These are the newest that keep `minSdk 21`; newer
  AndroidX releases need `minSdk 23`.
- Koin was removed from the library. The reader used to start and stop the
  global Koin instance, which shut down Koin in host apps that use it. It now
  builds its own objects (`ReaderViewModelFactory`).
- GestureViews is bundled instead of pulled from a personal fork on JitPack.
  See `android/third_party/README.md`.
- Kotlin synthetics (removed from Kotlin) replaced by `findViewById`.
- Software rendering (`hardwareAccelerated="false"`) is set on the reader
  activity only. It was set on `<application>`, which switched hardware
  acceleration off for the whole host app.
- The library declares the INTERNET permission and ships an R8 keep rule for
  its API models (apps that minify would otherwise fail to parse books).
- The sample app no longer signs in with an `appId` and `secretKey`. It takes a
  Worker URL or a pasted access token.
- Version is `2.0.0`: the coordinates changed and apps now need compile SDK 35+.

## React Native (new)

- `react-native`: the package `react-native-magicblox-reader`, a native module
  for React Native 0.77+ that opens the iOS and Android readers. Its JavaScript
  API is `open`, `goToNextPage`, `goToPreviousPage` and two event listeners.
- `react-native/example`: a starter app generated with the standard React
  Native 0.89 template, with the package wired in.
- The npm name `react-native-magicblox-reader` was free when this was written.
  Rename it in `react-native/package.json` if you publish under a scope.

## Starter apps and `run.sh` (new)

- `run.sh` starts the Worker locally, builds a starter app and launches it:
  `./run.sh ios`, `android`, `react-native ios`, `react-native android`.
  `GETTING_STARTED.md` is the guide that goes with it.
- The iOS example and Android sample take their Worker URL, book and dev
  mode from launch arguments, which is how `run.sh` configures them.
- Both allow plain `http` to `localhost` in debug so they can reach the local
  Worker: `NSAllowsLocalNetworking` on iOS, a debug-only manifest on Android.
- The local Worker listens on all network interfaces (`0.0.0.0`) so phones on
  the same Wi-Fi can reach it; `run.sh` prints the address to use. `--localhost`
  (or `npm run dev:local`) keeps it private.
- The iOS reader can now be presented as well as pushed; its close button
  dismisses it when it is not on a navigation stack. React Native relies on it.
- The minimum iOS version is 15 (was 13). Current Xcode refuses to build for
  anything older. The iOS example's `Podfile` raises older pods to iOS 15 too.

## Worker

- The Worker is now a proxy for the MagicBlox API instead of a token vendor.
  Apps never receive a MagicBlox token.
  - `POST /token` returns a session token made by the Worker (a JWT signed
    with HMAC SHA-256), valid for 30 minutes and only at that Worker.
  - `GET /book` and `GET /categories` require a session token and return
    MagicBlox's answer unchanged, query string and sub-paths included.
  - The Worker keeps the MagicBlox access token in memory and renews it when
    MagicBlox rejects it.
  - With `ALLOW_UNAUTHENTICATED=true`, `/token` still issues a session token
    (without running `authorizeCaller()`), and the other routes still need it.
- The Worker can read MagicBlox two ways, chosen by `ENDPOINT`:
  - `rapidapi` (the default, also when `ENDPOINT` is not set): calls
    `https://magicblox.p.rapidapi.com/v1` with `X-RapidAPI-Key` and
    `X-RapidAPI-Host`. Needs `RAPID_API_KEY`. No sign-in step and no `/v1` in
    the paths.
  - `direct`: calls `https://api.magicblox.com/v1`, signing in with
    `MAGICBLOX_APP_ID` and `MAGICBLOX_SECRET_KEY` as before.
  - `GET /health` reports which one is in use. Session tokens are tied to it,
    so one issued before a switch is refused afterwards.
  - **If you already have a `worker/.dev.vars` or a deployed Worker with only
    an `appId` and `secretKey`, it now needs `ENDPOINT=direct`**, because the
    default changed. `./run.sh` notices an older `.dev.vars` and offers to add
    the line. For a deployed Worker, change `ENDPOINT` in `wrangler.jsonc`.
  - The dev Worker (`--env dev`) is set to `direct`, on the assumption that
    the dev API is not offered on RapidAPI. Change `env.dev` in
    `wrangler.jsonc` if it is.
- `/book` and `/categories` both exist on the RapidAPI listing, which was read
  when this was written. The listing's third endpoint, `sandbox`, is not
  exposed by the Worker; add it to `PROXIED_PATHS` in `worker/src/index.ts` if
  you want it. That `/categories` exists at the same path on the direct API
  rests on the two APIs being the same apart from `/v1`.
- The readers and starters take the Worker's address (`workerURL`,
  `withWorkerUrl`, `workerUrl`) instead of a token URL.
- Optional `SESSION_SECRET` for signing session tokens; by default the key is
  derived from `RAPID_API_KEY`, or from `MAGICBLOX_SECRET_KEY` in direct mode.
- The local Worker listens on all network interfaces (`0.0.0.0`) so phones on
  the same Wi-Fi can reach it; `npm run dev:local` keeps it private.
- Dependencies updated (wrangler 4.176, TypeScript 7.1, current Workers types).
- Added `.dev.vars.example`, which the readme referred to but was missing, and
  git-ignored `.dev.vars`.
- Readme and comments cover Android and React Native as well as iOS.

## What was verified

| | |
|---|---|
| Worker | Type-checked, and run locally against a mock MagicBlox API. Session tokens: issued with a 30-minute life and no MagicBlox data in them; rejected when missing, expired, edited, unsigned, signed with another key, or issued for the other API. Proxy: `/book` and `/categories` passed through unchanged with query strings and sub-paths; other paths and methods refused; the MagicBlox token renewed when MagicBlox rejects it. Also: refusal by default, and `502` on wrong MagicBlox credentials. Both endpoints: with `rapidapi` (and with no `ENDPOINT` at all) the mock received the RapidAPI key and host headers, paths without `/v1`, no bearer token and no sign-in call; with `direct`, paths with `/v1` after a sign-in; a wrong or missing RapidAPI key and a misspelled `ENDPOINT` give `502` with the reason in the log. **Not run against the real RapidAPI or the real MagicBlox API.** |
| Release scripts (iOS and Android) | Run end to end against local git remotes, with a throwaway GPG key and a fake upload command. |
| Android publishing config | Run on a stand-in Java library with the same Gradle version; bundle layout, signatures and POM checked. |
| `run.sh` | Every command run with stand-ins for Xcode, CocoaPods, adb and Gradle, a real local Worker and a mock MagicBlox API: first-run setup for both endpoints (typed at the prompts and from environment variables), a wrong RapidAPI key, wrong MagicBlox credentials, a placeholder key, a misspelled `ENDPOINT`, an older `.dev.vars` without `ENDPOINT`, `--dev` with each endpoint, dev-API restart, `--book`, `--token`, `stop`. |
| React Native JavaScript | Type-checked (including deliberate errors), bundled for iOS and Android, and React Native's code generator and autolinking both pick the package up. |
| Swift, Kotlin and Java sources | Parsed for syntax errors only. **Not compiled.** The one Objective-C++ file was type-checked against stand-in headers, not the real React Native ones. |
| Android build, iOS build, React Native native builds, real Maven Central upload | **Not run.** |
