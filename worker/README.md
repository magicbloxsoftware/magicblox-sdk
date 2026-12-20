# MagicBlox Worker (Cloudflare Worker template)

A Worker that sits between your app and the MagicBlox API, so that your app
never holds a MagicBlox credential.

```
App  --POST /token-------------->  Worker                  (you decide who gets one)
     <--session token (30 min)---

App  --GET /book?nid=1 + token->  Worker  --GET /book?nid=1-->  MagicBlox
     <--book data, unchanged----          <--book data---------
```

- The Worker reads MagicBlox through
  [RapidAPI](https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox) by default, or
  from the MagicBlox API directly. `ENDPOINT` chooses; see
  [RapidAPI or direct](#rapidapi-or-direct).
- Your RapidAPI key, or your `appId` and `secretKey`, are Worker secrets. So
  is the MagicBlox access token the Worker fetches in direct mode. None of
  them is ever sent to an app.
- Apps get a **session token** from `/token`. The Worker creates it; it is
  valid for 30 minutes and only at this Worker. When it expires, the app asks
  for a new one.
- `/book` and `/categories` check the session token and return MagicBlox's
  answer as it is.

Using it is optional. If you have a backend of your own, it can do the same
job, or it can hand the reader a MagicBlox access token directly.

## Endpoints

| Route | Needs | Returns |
| --- | --- | --- |
| `GET /health` | nothing | `{ "ok": true, "endpoint": "rapidapi" }` (no upstream call) |
| `POST /token` | what `authorizeCaller()` checks | `{ "accessToken", "tokenType": "Bearer", "expiresIn": 1800, "expiresAt" }` |
| `GET /book?nid=<id>` | `Authorization: Bearer <session token>` | MagicBlox's `/book` answer |
| `GET /categories` | `Authorization: Bearer <session token>` | MagicBlox's `/categories` answer |

`/book` and `/categories` forward the query string and any sub-path to
MagicBlox unchanged, and pass the status and body back unchanged. No other
MagicBlox path is reachable; the list is `PROXIED_PATHS` in `src/index.ts`.

Errors are JSON:

| Status | `error` | Meaning |
| --- | --- | --- |
| `401` | `unauthorized` | `/token`: `authorizeCaller()` said no |
| `401` | `invalid_token` | `/book`, `/categories`: session token missing, expired or not from this Worker. Get a new one at `/token` |
| `405` | `method_not_allowed` | `/token` is `POST`; the others are `GET` |
| `502` | `upstream_error` | The Worker's settings are incomplete, or RapidAPI or MagicBlox refused its key or credentials or could not be reached. `wrangler tail` (or the `npm run dev` output) says which |

## Setup

```sh
npm install
cp .dev.vars.example .dev.vars   # fill in your RapidAPI key
npm run dev                      # http://localhost:8787

curl -X POST http://localhost:8787/token
curl -H "Authorization: Bearer <accessToken from above>" "http://localhost:8787/book?nid=578"
```

## RapidAPI or direct

| `ENDPOINT` | The Worker calls | Secrets it needs |
| --- | --- | --- |
| `rapidapi` (default) | `https://magicblox.p.rapidapi.com/v1/book`, `/categories` | `RAPID_API_KEY` |
| `direct` | `https://api.magicblox.com/v1/book`, `/v1/categories` | `MAGICBLOX_APP_ID`, `MAGICBLOX_SECRET_KEY` |

The data and the paths are the same, apart from the `/v1` prefix on the
direct API. With `rapidapi` the Worker adds `X-RapidAPI-Key` and
`X-RapidAPI-Host` to each request and there is no sign-in. With `direct` it
signs in with the `appId` and `secretKey` and sends the MagicBlox access
token as a bearer token. Apps see no difference.

| Setting | Where | Default |
| --- | --- | --- |
| `ENDPOINT` | `.dev.vars` locally, `vars` in `wrangler.jsonc` when deployed | `rapidapi` |
| `RAPID_API_KEY` | `.dev.vars`, or `wrangler secret put` | none |
| `RAPID_API_URL` | `wrangler.jsonc` | `https://magicblox.p.rapidapi.com/v1` |
| `MAGICBLOX_APP_ID`, `MAGICBLOX_SECRET_KEY` | `.dev.vars`, or `wrangler secret put` | none |
| `MAGICBLOX_API_URL` | `wrangler.jsonc` | `https://api.magicblox.com/v1` |

`X-RapidAPI-Host` is the host name of `RAPID_API_URL`. A value in `.dev.vars`
overrides the one in `wrangler.jsonc` for local runs.

If the secret that the chosen `ENDPOINT` needs is missing, or `ENDPOINT` is
anything other than `rapidapi` or `direct`, `/token` answers `502` and the log
says what to fix.

RapidAPI's listing also has a `sandbox` endpoint. The Worker does not expose
it; add `"/sandbox"` to `PROXIED_PATHS` if you want it.

## Before you deploy: implement `authorizeCaller`

`src/index.ts` contains an `authorizeCaller()` stub that returns `false`. Until
you implement it, a deployed Worker answers `401` to every `/token` request.
That is deliberate: an open `/token` would let anyone who finds the URL read
your books.

Common choices are validating your own user session token, Apple App Attest
or Play Integrity, or a subscription check. Avoid a static key compiled into
the app.

For local testing only, `ALLOW_UNAUTHENTICATED=true` in `.dev.vars` skips the
check. `/token` then gives a session token to anyone who asks; the session
token is still required for `/book` and `/categories` and still expires.
Never set this variable on a deployed Worker.

## Deploy

```sh
npx wrangler login
npx wrangler secret put RAPID_API_KEY
npm run deploy
```

To deploy against the MagicBlox API directly instead, set `ENDPOINT` to
`direct` in `wrangler.jsonc` and set `MAGICBLOX_APP_ID` and
`MAGICBLOX_SECRET_KEY` as secrets in place of `RAPID_API_KEY`.

For the dev API (a separate Worker, `magicblox-token-proxy-dev`). The dev API
is reached directly, so this Worker is set to `ENDPOINT` `direct`:

```sh
npx wrangler secret put MAGICBLOX_APP_ID --env dev
npx wrangler secret put MAGICBLOX_SECRET_KEY --env dev
npm run deploy:dev
```

A session token from one of the two Workers is not accepted by the other, and
neither is one issued before `ENDPOINT` was changed.

## Session tokens

Session tokens are JSON Web Tokens signed with HMAC SHA-256. They contain an
issue time, an expiry time 30 minutes later, and which MagicBlox API the
Worker fronts. They contain nothing from MagicBlox.

The signing key is derived from `RAPID_API_KEY` (from `MAGICBLOX_SECRET_KEY`
in direct mode), so there is nothing to set up. To be able to cancel every
outstanding session token without touching your key or credentials, set a
separate key and change it when needed:

```sh
npx wrangler secret put SESSION_SECRET
```

The lifetime is `SESSION_LIFETIME_SECONDS` in `src/index.ts`.

## Reaching the local Worker from a phone

`npm run dev` listens on all of your computer's network interfaces
(`0.0.0.0`), so apps can use:

- `http://localhost:8787` from the iOS Simulator, and from Android after
  `adb reverse tcp:8787 tcp:8787`
- `http://<your computer's address>:8787` from a phone on the same Wi-Fi

With `ALLOW_UNAUTHENTICATED=true`, anyone on that network can read books
through the Worker while it runs. On a network you do not trust, use
`npm run dev:local`, which listens on `localhost` only.

## Using it from the app

The MagicBlox readers in this repository do the whole exchange themselves.
Give them the Worker's address, plus whatever headers your `authorizeCaller()`
expects on `/token`.

iOS ([`../ios`](../ios)):

```swift
let reader = MBBookReaderViewController(
    nid: 1234,
    workerURL: URL(string: "https://<your-worker>.workers.dev")!,
    tokenRequestHeaders: ["Authorization": "Bearer \(userSignIn)"]
)
```

Android ([`../android`](../android)):

```kotlin
val config = MagicBloxReaderConfig.Builder()
    .withWorkerUrl("https://<your-worker>.workers.dev")
    .withTokenRequestHeader("Authorization", "Bearer $userSignIn")
    .build()
MagicBloxReaderFactory(this).getClient(config).show(1234)
```

React Native ([`../react-native`](../react-native)):

```ts
MagicBloxReader.open({
  bookId: 1234,
  workerUrl: 'https://<your-worker>.workers.dev',
  tokenRequestHeaders: { Authorization: `Bearer ${userSignIn}` },
});
```

The readers keep the session token in memory and ask for a new one when the
Worker rejects it. For your own calls, such as `/categories`, see "Calling the
Worker yourself" in [GETTING_STARTED.md](../GETTING_STARTED.md).

## Ideas for building on this

- **Rate limiting** per user or IP (Cloudflare's rate limiting binding or WAF rules).
- **Per-user session tokens**: have `authorizeCaller()` return who the caller
  is and put that in the session token, so `/book` can check what each user
  may read.
- **Caching** book and category answers at the edge (Workers Cache API or KV).
