# react-native-magicblox-reader

The MagicBlox reader for React Native. It opens the native iOS and Android
readers from JavaScript.

- React Native 0.77 or newer (New Architecture)
- iOS and Android

To see it running first, use the starter app: `./run.sh react-native ios` or
`./run.sh react-native android` from the repository root. See
[GETTING_STARTED.md](../GETTING_STARTED.md).

## Installation

```sh
npm install react-native-magicblox-reader
```

**iOS.** The native iOS reader is not on the CocoaPods registry, so say where
it comes from. In `ios/Podfile`, inside your app's target:

```ruby
pod 'MagicBloxSwift', :git => 'https://github.com/magicbloxsoftware/magicblox-sdk.git', :tag => '1.40.0'
pod 'SDWebImage', :modular_headers => true
```

Then `cd ios && pod install`.

**Android.** Nothing to add. The native Android reader comes from Maven
Central. To use a different version of it than this package's default, set
`magicbloxReaderVersion=<version>` in `android/gradle.properties`.

## Usage

```tsx
import MagicBloxReader from 'react-native-magicblox-reader';

MagicBloxReader.open({
  bookId: 1234,
  // Your MagicBlox Worker (see /worker):
  workerUrl: 'https://<your-worker>.workers.dev',
  // Sent with the reader's /token requests; whatever your Worker checks:
  tokenRequestHeaders: { Authorization: `Bearer ${userSignIn}` },
});
```

### `MagicBloxReader.open(options)`

Opens the reader full screen on top of your app.

| Option | Type | |
|---|---|---|
| `bookId` | `number` | Required. The book's `nid`. |
| `workerUrl` | `string` | Address of your MagicBlox Worker. The reader gets a 30-minute session token from it, loads the book through it, and re-authenticates when the token is rejected. Use this or `accessToken`. |
| `workerToken` | `string` | A session token you already got from the Worker's `/token`. Optional. |
| `tokenRequestHeaders` | `Record<string, string>` | Headers sent with the reader's `/token` requests. |
| `accessToken` | `string` | A MagicBlox access token; the reader then calls MagicBlox directly. |
| `devMode` | `boolean` | Use the MagicBlox dev API. Only with `accessToken`; a Worker decides for itself. |
| `startOnLastPage` | `boolean` | Open the book on its last page. |
| `orientation` | `'portrait' \| 'landscape'` | Lock the reader's orientation. Android only. |

### Turning pages

```ts
MagicBloxReader.goToNextPage();
MagicBloxReader.goToPreviousPage();
```

### Events

```ts
const pages = MagicBloxReader.addPageDisplayedListener(page => {
  console.log('showing page', page); // zero-based
});
const closed = MagicBloxReader.addBookClosedListener(() => {
  console.log('reader closed');
});

// when you no longer need them
pages.remove();
closed.remove();
```

## How it is built

| File | Role |
|---|---|
| `src/index.ts` | The typed JavaScript API above. |
| `src/NativeMagicBloxReader.ts` | The interface React Native generates native code from. |
| `ios/RCTMagicBloxReader.mm`, `ios/MagicBloxReaderBridge.swift` | iOS: forward calls to `MBBookReaderViewController`. |
| `android/src/main/java/.../MagicBloxReaderModule.java` | Android: forwards calls to `MagicBloxReader`. |
| `example` | The starter app. |
