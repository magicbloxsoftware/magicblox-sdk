# Getting started

This guide takes you from a fresh clone to a MagicBlox book open on screen, in
an iOS, Android or React Native app, with a Cloudflare Worker between your app
and MagicBlox so that no MagicBlox credential ever reaches the app.

There are two ways through it:

- **[Quick start](#quick-start)**: one command builds and launches a starter
  app that already works. Use it to see everything running, then build on it.
- **[Step by step](#the-worker)**: the same thing by hand, plus how to add the
  reader to an app you already have and how to deploy the Worker.

## How the pieces fit

```
your app ── POST /token ───────────────▶ Worker        you decide who gets one
         ◀── session token (30 min) ────

your app ── GET /book?nid=1 + session ─▶ Worker ── GET /book?nid=1 ─▶ MagicBlox
         ◀── book data, unchanged ──────        ◀── book data ──────  (through RapidAPI,
                                                                       or directly)
```

Your app only ever talks to your Worker.

- The Worker holds your MagicBlox access and keeps it to itself. By default
  that is a **RapidAPI key**, because the Worker reads MagicBlox through
  [RapidAPI](https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox). If MagicBlox gave you an
  `appId` and `secretKey` instead, the Worker can use the MagicBlox API
  directly. One setting, `ENDPOINT`, chooses; see
  [RapidAPI or direct](#rapidapi-or-direct).
- The app asks the Worker for a **session token** at `/token`. The Worker
  creates it. It is valid for 30 minutes and only at your Worker; it is not a
  MagicBlox token or a RapidAPI key and is useless anywhere else.
- The app sends the session token with each request to `/book` or
  `/categories`. The Worker checks it, fetches from MagicBlox, and passes the
  answer through as it is.
- When the session token expires the Worker answers `401` and the app asks for
  a new one at `/token`.

The readers do all of this for you: give them the Worker's address and they
fetch the token, load the book, and get a new token when the old one runs out.
You only handle the session token yourself for calls of your own, such as
`/categories`; see [Calling the Worker yourself](#calling-the-worker-yourself).

## What you need

| To build | You need |
|---|---|
| Anything | [Node.js](https://nodejs.org) 22 or newer, and either a RapidAPI key subscribed to [MagicBlox on RapidAPI](https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox) (the default) or an `appId` and `secretKey` from MagicBlox |
| iOS | A Mac with Xcode, and CocoaPods (`brew install cocoapods`) |
| Android | Android Studio (it brings the JDK and the Android SDK) and an emulator or a device |
| React Native | The iOS and/or Android row above |
| Deploying the Worker | A free [Cloudflare](https://dash.cloudflare.com/sign-up) account |

`./run.sh doctor` tells you which of these it can find.

## Quick start

```sh
git clone https://github.com/magicbloxsoftware/magicblox-sdk.git
cd magicblox-sdk
./run.sh doctor
```

Then run the one you want:

```sh
./run.sh ios
./run.sh android
./run.sh react-native ios
./run.sh react-native android
```

The first run asks whether the Worker should use RapidAPI (the default) or
the MagicBlox API directly, and then for your RapidAPI key, or your `appId`
and `secretKey`. After that each command:

1. starts the Worker on your computer on port 8787, if it is not already
   running, and checks that it can read from MagicBlox
2. installs what the starter app needs and builds it
3. launches it in the iOS Simulator or on your Android emulator or device,
   pointed at the Worker

Tap the button in the app to open a book.

| Option | What it does |
|---|---|
| `--book 937` | Opens this book instead of the starter's default (iOS and Android starters) |
| `--dev` | Makes the Worker use the MagicBlox dev API. Needs `ENDPOINT=direct` and dev credentials; see [Dev API](#dev-api) |
| `--localhost` | Keeps the Worker private to your computer; see [Phones and the local Worker](#phones-and-the-local-worker) |
| `--token <accessToken>` | Skips the Worker: gives the app this MagicBlox access token and lets it call MagicBlox directly (iOS and Android starters) |

Other commands:

```sh
./run.sh worker    # run only the Worker, in this terminal
./run.sh stop      # stop the Worker an app command left running
./run.sh help
```

Your answers are saved in `worker/.dev.vars`, on your computer only. Git
ignores that file. Edit it to change them, or delete it to be asked again. To
skip the questions, set `RAPID_API_KEY` (or `MAGICBLOX_APP_ID` and
`MAGICBLOX_SECRET_KEY`) in your shell before the first run.

### The starter apps

Each starter is an ordinary project that you can open and keep building on.

| Starter | Where | Open it with | Start reading at |
|---|---|---|---|
| iOS | `ios/Example` | `Reader Example.xcworkspace` in Xcode | `ViewController.swift` |
| Android | `android` (module `sample`) | the `android` folder in Android Studio | `MainActivity.kt` |
| React Native | `react-native/example` | your editor | `App.tsx` |

The starters use the reader from this clone, so a change you make to the
reader's own code shows up in them on the next build.

## The Worker

The Worker lives in [`worker`](worker).

| Route | Needs | Returns |
|---|---|---|
| `GET /health` | nothing | `{ "ok": true }` |
| `POST /token` | whatever your `authorizeCaller()` checks | `{ "accessToken": "<session token>", "tokenType": "Bearer", "expiresIn": 1800, "expiresAt": "..." }` |
| `GET /book?nid=<id>` | a session token | MagicBlox's `/book` answer, unchanged |
| `GET /categories` | a session token | MagicBlox's `/categories` answer, unchanged |

`/book` and `/categories` forward the query string and any sub-path
(`/categories/...`) to MagicBlox as they are. Nothing else on the MagicBlox
API is reachable through the Worker; to expose another path, add it to
`PROXIED_PATHS` in `worker/src/index.ts`.

A request without a valid session token gets `401` with
`{ "error": "invalid_token" }`. That is the signal to call `/token` again.

### Run it on your computer

This is what `./run.sh worker` does:

```sh
cd worker
npm install
cp .dev.vars.example .dev.vars     # then put your RapidAPI key in it
npm run dev                        # http://localhost:8787
```

`curl http://localhost:8787/health` answers
`{"ok":true,"endpoint":"rapidapi"}`, which tells you which API the running
Worker uses.

Try it from another terminal:

```sh
# 1. get a session token
curl -X POST http://localhost:8787/token
# {"accessToken":"eyJhbGciOi...","tokenType":"Bearer","expiresIn":1800,"expiresAt":"..."}

# 2. use it
curl -H "Authorization: Bearer eyJhbGciOi..." "http://localhost:8787/book?nid=937"
curl -H "Authorization: Bearer eyJhbGciOi..." "http://localhost:8787/categories"
```

`.dev.vars.example` sets `ALLOW_UNAUTHENTICATED=true`. With it, `/token` gives
a session token to anyone who asks, without running `authorizeCaller()`. The
session token is still required for `/book` and `/categories`, and it still
expires after 30 minutes. That is what you want on your own computer, and what
you must not have on a deployed Worker.

### RapidAPI or direct

MagicBlox is offered two ways, and the Worker can use either. `ENDPOINT`
chooses:

| `ENDPOINT` | The Worker calls | It needs |
|---|---|---|
| `rapidapi` (the default) | `https://magicblox.p.rapidapi.com/v1/book`, `/categories` | `RAPID_API_KEY`: the key of a RapidAPI account subscribed to [MagicBlox](https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox) |
| `direct` | `https://api.magicblox.com/v1/book`, `/v1/categories` | `MAGICBLOX_APP_ID` and `MAGICBLOX_SECRET_KEY`, from MagicBlox |

The two return the same data. The paths are the same too, except that the
direct API has `/v1` in front. What differs is how the Worker proves who it
is:

- **`rapidapi`**: it adds `X-RapidAPI-Key` and
  `X-RapidAPI-Host: magicblox.p.rapidapi.com` to each request. There is no
  sign-in step.
- **`direct`**: it signs in with the `appId` and `secretKey`, keeps the
  MagicBlox access token in memory, and sends it as a bearer token.

Your app cannot tell the difference: `/token`, `/book` and `/categories` on
the Worker behave the same either way, so switching is a Worker setting and
nothing in the app changes. If `ENDPOINT` is missing, the Worker uses
`rapidapi`.

Locally, set it in `worker/.dev.vars`:

```sh
ENDPOINT=rapidapi
RAPID_API_KEY=...

# or
ENDPOINT=direct
MAGICBLOX_APP_ID=...
MAGICBLOX_SECRET_KEY=...
```

then restart the Worker (`./run.sh stop`, and run your command again). For a
deployed Worker, `ENDPOINT` is in `worker/wrangler.jsonc` and the key or
credentials are secrets; see [Deploy it](#deploy-it).

A session token is tied to the API the Worker used when it issued it, so
after switching, apps get `401` once and fetch a new one, which the readers do
by themselves.

Use of MagicBlox through RapidAPI is subject to the plan, request limits and
terms shown on the [RapidAPI listing](https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox).

### Phones and the local Worker

The local Worker listens on all of your computer's network interfaces
(`0.0.0.0`), not only on `localhost`, so that a phone can reach it. Which
address an app uses depends on where the app runs:

| The app runs on | Worker address |
|---|---|
| iOS Simulator | `http://localhost:8787` |
| Android emulator, or an Android phone on USB | `http://localhost:8787`, after `adb reverse tcp:8787 tcp:8787` |
| A phone on the same Wi-Fi | `http://<your computer's address>:8787` |

`./run.sh` prints the Wi-Fi address when it starts the Worker, for example
`http://192.168.1.23:8787`. `0.0.0.0` itself is not an address an app can
connect to; it only means "listen everywhere".

The starters launched by `./run.sh` use `localhost`. To run a starter on a
phone over Wi-Fi, give it the Wi-Fi address: type it into the Worker URL field
(Android and React Native starters) or set `workerURL` in
`ViewController.swift` (iOS starter). The first time, iOS asks for permission
to find devices on the local network; allow it.

Because the local Worker hands a session token to anyone who asks, anyone on
the same network can read books through it while it runs. On a network you do
not trust, keep it private with `./run.sh <app> --localhost` (or
`npm run dev:local` in `worker`), and stop it when you are done.

### Deploy it

Do this when you are ready for the app to work away from your computer.

**1. Decide who may get a session token.** Open `worker/src/index.ts` and
write `authorizeCaller()`. It receives the `/token` request and returns `true`
or `false`. Until you write it, a deployed Worker refuses every `/token`
request, on purpose: an open `/token` route would let anyone who finds the URL
read your books.

Typical checks are your own user's sign-in, Apple App Attest or Google Play
Integrity, or an active subscription. For example, if your users sign in
against your own auth service:

```ts
async function authorizeCaller(request: Request, env: Env): Promise<boolean> {
  const authorization = request.headers.get('Authorization');
  if (!authorization) return false;
  // Ask your auth service whether this user is signed in.
  const res = await fetch('https://auth.example.com/session', {
    headers: { Authorization: authorization },
  });
  return res.ok;
}
```

Do not use a fixed key compiled into the app; that only moves the secret.

**2. Deploy.**

```sh
cd worker
npx wrangler login
npx wrangler secret put RAPID_API_KEY
npm run deploy
```

That is for the default, `ENDPOINT` set to `rapidapi` in
`worker/wrangler.jsonc`. To deploy against the MagicBlox API directly, change
`ENDPOINT` there to `direct` and set these two secrets instead:

```sh
npx wrangler secret put MAGICBLOX_APP_ID
npx wrangler secret put MAGICBLOX_SECRET_KEY
```

Wrangler prints the Worker's address, like
`https://magicblox-token-proxy.<your-subdomain>.workers.dev`. That address is
what you give the reader.

**3. Use it in the app.** Replace `http://localhost:8787` with the deployed
address, and send whatever `authorizeCaller()` checks as a header on the
`/token` request. The sections below show where.

Session tokens are signed with a key derived from `RAPID_API_KEY` (or from
`MAGICBLOX_SECRET_KEY` when `ENDPOINT` is `direct`), so there is nothing more
to configure. If you want to be able to cancel every outstanding session
token without changing your key or credentials, set a separate key with
`npx wrangler secret put SESSION_SECRET` and change it when you need to.

### Dev API

MagicBlox has a separate dev API with its own `appId` and `secretKey`. It is
reached directly, not through RapidAPI, so it always uses `ENDPOINT=direct`.
The Worker template defines a second Worker for it, already set that way:

```sh
npx wrangler secret put MAGICBLOX_APP_ID --env dev
npx wrangler secret put MAGICBLOX_SECRET_KEY --env dev
npm run deploy:dev
```

Locally, `./run.sh <app> --dev` runs the Worker against the dev API; first
put `ENDPOINT=direct` and your dev `appId` and `secretKey` in
`worker/.dev.vars`. Which API is used is the Worker's
decision, so the app needs no dev setting: point it at the dev Worker. A
session token from one Worker is not accepted by the other.

### Calling the Worker yourself

The readers only need `/book`. For anything else, such as listing categories
for a browse screen, your app calls the Worker directly and keeps track of the
session token itself:

1. `POST /token`, with whatever your `authorizeCaller()` checks. Keep the
   `accessToken` from the answer, in memory.
2. Send it as `Authorization: Bearer <token>` on each request.
3. On `401`, go back to step 1 and repeat the request once.

In JavaScript:

```ts
const WORKER_URL = 'https://<your-worker>.workers.dev';
let sessionToken: string | null = null;

async function getSessionToken(): Promise<string> {
  const res = await fetch(`${WORKER_URL}/token`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${userSignIn}` }, // what authorizeCaller() checks
  });
  if (!res.ok) throw new Error(`The Worker refused a session token (${res.status})`);
  return (await res.json()).accessToken;
}

async function workerGet(path: string): Promise<Response> {
  sessionToken ??= await getSessionToken();
  let res = await fetch(`${WORKER_URL}${path}`, {
    headers: { Authorization: `Bearer ${sessionToken}` },
  });
  if (res.status === 401) {
    // The session token expired (they last 30 minutes): get a new one, once.
    sessionToken = await getSessionToken();
    res = await fetch(`${WORKER_URL}${path}`, {
      headers: { Authorization: `Bearer ${sessionToken}` },
    });
  }
  return res;
}

const categories = await (await workerGet('/categories')).json();
```

If you already hold a session token, you can hand it to the reader so that it
does not fetch its own (`workerToken`, shown in each section below). The
reader still gets a new one from `/token` if yours is rejected.

### Using your own backend

Any server can stand in for the Worker, as long as it serves the same routes:
`POST /token` answering `{ "accessToken": "..." }`, and `GET /book?nid=<id>`
answering what MagicBlox's `/book` does, with `401` when the token is not
accepted.

The older way also still works: get a MagicBlox access token on your server,
pass it to the reader as `accessToken`, and the reader calls the MagicBlox API
directly. That puts a MagicBlox token on the device, which the Worker avoids.

## iOS

### Run the starter

```sh
./run.sh ios
```

By hand: start the Worker, then

```sh
cd ios/Example
pod install
open "Reader Example.xcworkspace"
```

In `ViewController.swift` set `workerURL` to your Worker's address and
`bookNid` to a book, then run.

### Add the reader to your own app

In Xcode choose **File > Add Package Dependencies...** and paste
`https://github.com/magicbloxsoftware/magicblox-sdk`. (CocoaPods instructions
are in [`ios/README.md`](ios/README.md).) Then:

```swift
import MagicBloxSwift

let reader = MBBookReaderViewController(
    nid: 1234,
    workerURL: URL(string: "https://<your-worker>.workers.dev")!,
    // Sent with the reader's /token requests; what authorizeCaller() checks:
    tokenRequestHeaders: ["Authorization": "Bearer \(userSignIn)"]
    // workerToken: sessionToken,   // optional: a session token you already have
)
navigationController?.show(reader, sender: nil)   // or present(reader, animated: true)
```

To test against a Worker on your Mac (`http://localhost:8787`), allow local
networking in the app's `Info.plist`: under `NSAppTransportSecurity` set
`NSAllowsLocalNetworking` to `YES`. The starter already has this.

Everything else the reader can do is in [`ios/README.md`](ios/README.md).

## Android

### Run the starter

```sh
./run.sh android
```

By hand: start the Worker and an emulator, then

```sh
adb reverse tcp:8787 tcp:8787      # lets the device reach localhost:8787 on your computer
cd android
./gradlew :sample:installDebug
```

Open the app, enter `http://localhost:8787` as the Worker URL and press Start.
To open the project, choose the `android` folder in Android Studio.

### Add the reader to your own app

In the app module's `build.gradle`:

```groovy
dependencies {
    implementation 'io.github.magicbloxsoftware:magicbloxreader:2.0.0'
}
```

Then, in an activity:

```kotlin
val config = MagicBloxReaderConfig.Builder()
    .withWorkerUrl("https://<your-worker>.workers.dev")
    // Sent with the reader's /token requests; what authorizeCaller() checks:
    .withTokenRequestHeader("Authorization", "Bearer $userSignIn")
    // .withWorkerToken(sessionToken)   // optional: a session token you already have
    .build()

MagicBloxReaderFactory(this).getClient(config).show(1234)
```

Android blocks plain `http` by default. To test against a Worker on your
computer, allow it for debug builds only, as the starter does in
`sample/src/debug/AndroidManifest.xml`. Your deployed Worker is `https` and
needs nothing.

Everything else the reader can do is in
[`android/README.md`](android/README.md).

## React Native

### Run the starter

```sh
./run.sh react-native ios
./run.sh react-native android
```

By hand, after starting the Worker:

```sh
cd react-native/example
npm install

# iOS
(cd ios && pod install)
npx react-native run-ios

# Android
(cd ../../android && ./gradlew :MagicBloxReader:publishReleasePublicationToMavenLocal)
adb reverse tcp:8787 tcp:8787
npx react-native run-android
```

The Android lines build the native reader into your local Maven repository,
which is where the starter looks for it.

### Add the reader to your own app

```sh
npm install react-native-magicblox-reader
```

iOS needs two lines in `ios/Podfile`, inside your app's target, then
`pod install`:

```ruby
pod 'MagicBloxSwift', :git => 'https://github.com/magicbloxsoftware/magicblox-sdk.git', :tag => '1.40.0'
pod 'SDWebImage', :modular_headers => true
```

Android needs nothing extra. Then:

```tsx
import MagicBloxReader from 'react-native-magicblox-reader';

MagicBloxReader.open({
  bookId: 1234,
  workerUrl: 'https://<your-worker>.workers.dev',
  // Sent with the reader's /token requests; what authorizeCaller() checks:
  tokenRequestHeaders: { Authorization: `Bearer ${userSignIn}` },
  // workerToken: sessionToken,   // optional: a session token you already have
});

const subscription = MagicBloxReader.addPageDisplayedListener(page => {
  console.log('showing page', page);
});
// later: subscription.remove();
```

The package needs React Native 0.77 or newer. More in
[`react-native/README.md`](react-native/README.md).

## Going to production

- [ ] `authorizeCaller()` in the Worker is written and tested
- [ ] The Worker is deployed and `ALLOW_UNAUTHENTICATED` is not set on it
- [ ] The app uses the deployed `https://…` address, not `localhost`
- [ ] The app sends what `authorizeCaller()` checks in `tokenRequestHeaders`
- [ ] No RapidAPI key, `appId`, `secretKey` or MagicBlox access token appears anywhere in the app

## If something goes wrong

| What you see | What to do |
|---|---|
| `run.sh`: "RapidAPI refused the Worker's request or could not be reached" | `RAPID_API_KEY` in `worker/.dev.vars` is wrong, the RapidAPI account is not subscribed to [MagicBlox](https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox), or you are offline. Fix the file, `./run.sh stop`, run again. `.run/worker.log` has the detail. |
| `run.sh`: "could not sign in to the MagicBlox … API" | `ENDPOINT` is `direct` and the `appId` or `secretKey` in `worker/.dev.vars` is wrong for that API, or you are offline. Fix the file, `./run.sh stop`, run again. |
| `run.sh`: "ENDPOINT=rapidapi (the default) but has no RAPID_API_KEY" | Add `RAPID_API_KEY=…` to `worker/.dev.vars`, or add `ENDPOINT=direct` if you use an `appId` and `secretKey`. |
| `run.sh`: "--dev needs ENDPOINT=direct" | The dev API is not on RapidAPI. Put `ENDPOINT=direct` and your dev `appId` and `secretKey` in `worker/.dev.vars`. |
| The app says "Error retrieving book" | Walk through the two `curl` commands under [Run it on your computer](#run-it-on-your-computer) against your Worker. On `/token`, `401` means `authorizeCaller()` refused and `502` means the Worker's settings are incomplete or MagicBlox refused its credentials. On `/book`, `401` means the session token is missing or expired and `502` means RapidAPI or MagicBlox refused the Worker's key; anything else is the API's own answer, so check that the book ID exists on the API the Worker uses, and with RapidAPI that your plan's request limit is not used up (`429`). |
| `/book` or `/categories` answers `401 invalid_token` | The session token is missing, older than 30 minutes, or was issued for a different API (dev and production, and RapidAPI and direct, do not accept each other's). Call `/token` again. |
| It works in the Simulator but not on a real phone | `localhost` on a phone is the phone. Use the Wi-Fi address `./run.sh` prints, or your deployed Worker's address. See [Phones and the local Worker](#phones-and-the-local-worker). |
| A phone on Wi-Fi still cannot reach the Worker | Check the phone and computer are on the same network, that the Worker was not started with `--localhost`, and that your computer's firewall allows incoming connections to `node` and `workerd`. Guest and corporate Wi-Fi often block device-to-device traffic. |
| iOS: "…depends upon SDWebImage, which does not define modules" | Add `pod 'SDWebImage', :modular_headers => true` to the Podfile, or use `use_frameworks!`. |
| Android: "Cleartext HTTP traffic to localhost not permitted" | See the note about plain `http` under [Android](#android). |
| React Native: "MagicBloxStarter has not been registered" or "React Native version mismatch" | The app loaded JavaScript from another React Native project's dev server (Metro), which was already running on port 8081. Stop that server (Ctrl+C in its terminal window), then run the starter again. `./run.sh` checks for this first. |
| iOS: "deployment target … is set to 13.0, but the range of supported deployment target versions is 15.0 to …" | Your Xcode no longer builds for that iOS version. The reader and starter are set to iOS 15; in your own app raise the deployment target to 15.0 or later. If a pod is named, raise it in a `post_install` block as `ios/Example/Podfile` does. |
| React Native Android: cannot find `io.github.magicbloxsoftware:magicbloxreader` | Run `./run.sh react-native android`, which builds it into your local Maven repository first. |
| `run.sh`: "Something is already answering at http://localhost:8787" | Another program is using the port. Stop it, or pick another port: `MAGICBLOX_WORKER_PORT=8790 ./run.sh ios`. |
