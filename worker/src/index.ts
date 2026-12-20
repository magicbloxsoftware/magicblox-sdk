/**
 * MagicBlox API proxy
 *
 * Apps talk to this Worker and never to MagicBlox. The Worker keeps the
 * MagicBlox credentials (appId, secretKey) and the MagicBlox access token to
 * itself, and passes API data through unchanged.
 *
 *   App  --POST /token-------------->  Worker                  (you decide who gets one)
 *        <--{accessToken: <session>}--
 *
 *   App  --GET /book?nid=1  + token->  Worker  --GET /book?nid=1 + MagicBlox token-->  MagicBlox
 *        <--book data, unchanged-----          <--book data---------------------------
 *
 * The token an app receives is a session token made by this Worker. It is
 * valid for 30 minutes and only for this Worker; it is not a MagicBlox token
 * and cannot be used against the MagicBlox API. When it expires the app asks
 * for a new one at /token.
 *
 * Routes
 *   GET  /health        liveness check
 *   POST /token         returns a session token (see authorizeCaller below)
 *   GET  /book          needs a session token; forwards to MagicBlox /book
 *   GET  /categories    needs a session token; forwards to MagicBlox /categories
 *
 * Where the Worker gets MagicBlox data from is set by ENDPOINT:
 *
 *   rapidapi (default)  MagicBlox on RapidAPI. The Worker sends your RapidAPI
 *                       key (RAPID_API_KEY) with each request.
 *   direct              The MagicBlox API itself. The Worker signs in with your
 *                       appId and secretKey and sends the access token it gets.
 *
 * Either way the paths are the same, and none of those credentials reach an app.
 *
 * The MagicBlox readers in /ios, /android and /react-native take this Worker's
 * URL and do all of the above themselves.
 */

export interface Env {
	/**
	 * Which MagicBlox API to use: "rapidapi" (default) or "direct".
	 * Set in wrangler.jsonc; override locally in .dev.vars.
	 */
	ENDPOINT?: string;

	// ENDPOINT = "rapidapi"
	/** Base URL of MagicBlox on RapidAPI, set in wrangler.jsonc. */
	RAPID_API_URL?: string;
	/** Secret: `wrangler secret put RAPID_API_KEY` */
	RAPID_API_KEY?: string;

	// ENDPOINT = "direct"
	/** Base URL of the MagicBlox API, set in wrangler.jsonc (differs per environment). */
	MAGICBLOX_API_URL?: string;
	/** Secret: `wrangler secret put MAGICBLOX_APP_ID` */
	MAGICBLOX_APP_ID?: string;
	/** Secret: `wrangler secret put MAGICBLOX_SECRET_KEY` */
	MAGICBLOX_SECRET_KEY?: string;

	/**
	 * Optional secret used to sign session tokens. When it is not set, a signing
	 * key is derived from RAPID_API_KEY or MAGICBLOX_SECRET_KEY, so there is
	 * nothing extra to configure. Set it if you want to be able to invalidate
	 * every session token without changing those credentials.
	 */
	SESSION_SECRET?: string;
	/** Local development only. Set to "true" in .dev.vars to skip authorizeCaller(). */
	ALLOW_UNAUTHENTICATED?: string;
}

/** How long a session token is valid. */
const SESSION_LIFETIME_SECONDS = 30 * 60;

/** MagicBlox API paths that apps may read through this Worker. */
const PROXIED_PATHS = ["/book", "/categories"];

const DEFAULT_RAPID_API_URL = "https://magicblox.p.rapidapi.com/v1";
const DEFAULT_MAGICBLOX_API_URL = "https://api.magicblox.com/v1";

export default {
	async fetch(request: Request, env: Env): Promise<Response> {
		const url = new URL(request.url);

		if (url.pathname === "/health") {
			return json({ ok: true, endpoint: endpointName(env) });
		}

		if (url.pathname === "/token") {
			if (request.method !== "POST") {
				return json({ error: "method_not_allowed" }, 405, { Allow: "POST" });
			}
			return handleToken(request, env);
		}

		if (isProxiedPath(url.pathname)) {
			if (request.method !== "GET") {
				return json({ error: "method_not_allowed" }, 405, { Allow: "GET" });
			}
			return handleProxy(request, env, url);
		}

		return json({ error: "not_found" }, 404);
	},
} satisfies ExportedHandler<Env>;

// ------------------------------------------------------------------ /token

async function handleToken(request: Request, env: Env): Promise<Response> {
	const allowed =
		env.ALLOW_UNAUTHENTICATED === "true" || (await authorizeCaller(request, env));
	if (!allowed) {
		return json({ error: "unauthorized" }, 401);
	}

	try {
		const upstream = resolveUpstream(env);
		// Fail here, not on the first /book request, if the credentials are missing or wrong.
		await upstreamHeaders(env, upstream);

		const now = Math.floor(Date.now() / 1000);
		const expiresAt = now + SESSION_LIFETIME_SECONDS;
		const accessToken = await signSessionToken(env, upstream, { iat: now, exp: expiresAt });
		return json({
			accessToken,
			tokenType: "Bearer",
			expiresIn: SESSION_LIFETIME_SECONDS,
			expiresAt: new Date(expiresAt * 1000).toISOString(),
		});
	} catch (err) {
		// Log the detail for `wrangler tail`; never return upstream detail to the client.
		console.error("Could not issue a session token:", err);
		return json({ error: "upstream_error" }, 502);
	}
}

/**
 * TODO: decide who is allowed to get a session token.
 *
 * This is the one piece every project has to write for itself. Until you do,
 * the Worker rejects every /token request (unless ALLOW_UNAUTHENTICATED is
 * "true", which is for local development only).
 *
 * Do NOT solve this with a static key compiled into the app; that just moves
 * the embedded-secret problem here. Typical options:
 *
 *   - Verify your own user session: read the Authorization header and validate
 *     the JWT / session token issued by your sign-in system.
 *   - Verify the device: Apple App Attest or DeviceCheck on iOS, Play Integrity
 *     on Android.
 *   - Check an entitlement: e.g. confirm the user has an active subscription.
 *
 * Return true to issue a session token, false to respond 401.
 */
async function authorizeCaller(request: Request, env: Env): Promise<boolean> {
	return false;
}

// ----------------------------------------------------- /book, /categories

function isProxiedPath(pathname: string): boolean {
	return PROXIED_PATHS.some((path) => pathname === path || pathname.startsWith(`${path}/`));
}

/** Checks the session token, then returns MagicBlox's answer unchanged. */
async function handleProxy(request: Request, env: Env, url: URL): Promise<Response> {
	try {
		const upstream = resolveUpstream(env);

		const sessionToken = bearerToken(request);
		if (!sessionToken || !(await verifySessionToken(env, upstream, sessionToken))) {
			// 401 tells the app to get a new session token at /token and try again.
			return json({ error: "invalid_token" }, 401, {
				"WWW-Authenticate": 'Bearer error="invalid_token"',
			});
		}

		// Same path and query on both endpoints; only the base URL differs.
		const target = `${upstream.baseUrl}${url.pathname}${url.search}`;

		let res = await fetchUpstream(target, await upstreamHeaders(env, upstream));
		if (res.status === 401 && upstream.kind === "direct") {
			// The cached MagicBlox token has expired: get a new one and try once more.
			res = await fetchUpstream(target, await upstreamHeaders(env, upstream, true));
		}
		if (res.status === 401 || res.status === 403) {
			// The upstream is refusing this Worker's credentials. That is not the
			// app's session being invalid, so do not answer 401.
			throw new Error(`${upstream.kind} endpoint responded ${res.status} to ${url.pathname}`);
		}

		const headers = new Headers({ "Cache-Control": "no-store" });
		const contentType = res.headers.get("Content-Type");
		if (contentType) {
			headers.set("Content-Type", contentType);
		}
		return new Response(res.body, { status: res.status, headers });
	} catch (err) {
		console.error("MagicBlox request failed:", err);
		return json({ error: "upstream_error" }, 502);
	}
}

function bearerToken(request: Request): string | null {
	const match = /^Bearer\s+(.+)$/i.exec(request.headers.get("Authorization") ?? "");
	return match ? match[1].trim() : null;
}

function fetchUpstream(target: string, credentials: Record<string, string>): Promise<Response> {
	return fetch(target, { headers: { ...credentials, Accept: "application/json" } });
}

// ------------------------------------------------------- which MagicBlox API

type Upstream =
	| { kind: "rapidapi"; baseUrl: string; host: string; key: string }
	| { kind: "direct"; baseUrl: string };

/** The ENDPOINT setting, lower-cased. Empty or missing means "rapidapi". */
function endpointName(env: Env): string {
	return (env.ENDPOINT ?? "").trim().toLowerCase() || "rapidapi";
}

/** Works out where MagicBlox data comes from. Throws when the configuration is incomplete. */
function resolveUpstream(env: Env): Upstream {
	const endpoint = endpointName(env);

	if (endpoint === "rapidapi") {
		if (!env.RAPID_API_KEY) {
			throw new Error('ENDPOINT is "rapidapi" but the RAPID_API_KEY secret is not set');
		}
		const baseUrl = trimSlashes(env.RAPID_API_URL || DEFAULT_RAPID_API_URL);
		return { kind: "rapidapi", baseUrl, host: new URL(baseUrl).host, key: env.RAPID_API_KEY };
	}

	if (endpoint === "direct") {
		return { kind: "direct", baseUrl: trimSlashes(env.MAGICBLOX_API_URL || DEFAULT_MAGICBLOX_API_URL) };
	}

	throw new Error(`ENDPOINT must be "rapidapi" or "direct", not "${endpoint}"`);
}

function trimSlashes(url: string): string {
	return url.trim().replace(/\/+$/, "");
}

/** The headers that authenticate this Worker to the upstream. */
async function upstreamHeaders(
	env: Env,
	upstream: Upstream,
	forceRefresh = false,
): Promise<Record<string, string>> {
	if (upstream.kind === "rapidapi") {
		return { "X-RapidAPI-Key": upstream.key, "X-RapidAPI-Host": upstream.host };
	}
	return { Authorization: `Bearer ${await getMagicBloxToken(env, upstream.baseUrl, forceRefresh)}` };
}

// ------------------------------- MagicBlox access token (ENDPOINT = "direct")

/** The MagicBlox access token, kept in memory and never sent to an app. */
let cachedMagicBloxToken: { token: string; apiUrl: string; refreshAt: number } | null = null;

/** Used when MagicBlox's token does not say when it expires. */
const DEFAULT_MAGICBLOX_TOKEN_LIFETIME_MS = 10 * 60 * 1000;

async function getMagicBloxToken(env: Env, apiUrl: string, forceRefresh = false): Promise<string> {
	const cached = cachedMagicBloxToken;
	if (!forceRefresh && cached && cached.apiUrl === apiUrl && Date.now() < cached.refreshAt) {
		return cached.token;
	}

	const token = await fetchMagicBloxToken(env, apiUrl);
	const expiresAtMs = jwtExpiryMs(token);
	cachedMagicBloxToken = {
		token,
		apiUrl,
		// Refresh a minute early so a token never expires mid-request.
		refreshAt: expiresAtMs ? expiresAtMs - 60_000 : Date.now() + DEFAULT_MAGICBLOX_TOKEN_LIFETIME_MS,
	};
	return token;
}

/** Exchanges the app credentials for a MagicBlox access token. */
async function fetchMagicBloxToken(env: Env, apiUrl: string): Promise<string> {
	if (!env.MAGICBLOX_APP_ID || !env.MAGICBLOX_SECRET_KEY) {
		throw new Error(
			'ENDPOINT is "direct" but the MAGICBLOX_APP_ID / MAGICBLOX_SECRET_KEY secrets are not set',
		);
	}

	const res = await fetch(`${apiUrl}/authentication`, {
		method: "POST",
		headers: { "Content-Type": "application/json" },
		body: JSON.stringify({
			strategy: "local",
			appId: env.MAGICBLOX_APP_ID,
			secretKey: env.MAGICBLOX_SECRET_KEY,
		}),
	});

	if (!res.ok) {
		throw new Error(`MagicBlox responded ${res.status} to /authentication`);
	}

	const data = (await res.json()) as { accessToken?: unknown };
	if (typeof data.accessToken !== "string" || data.accessToken.length === 0) {
		throw new Error("MagicBlox response did not contain an accessToken");
	}
	return data.accessToken;
}

/** Reads the expiry time out of a JWT without verifying it. Null if there is none. */
function jwtExpiryMs(token: string): number | null {
	const parts = token.split(".");
	if (parts.length !== 3) {
		return null;
	}
	try {
		const payload = JSON.parse(new TextDecoder().decode(base64UrlDecode(parts[1]))) as {
			exp?: unknown;
		};
		return typeof payload.exp === "number" ? payload.exp * 1000 : null;
	} catch {
		return null;
	}
}

// ---------------------------------------------------------- session tokens
//
// Session tokens are JSON Web Tokens signed with HMAC SHA-256 (HS256).

const SESSION_ISSUER = "magicblox-worker";

interface SessionClaims {
	iss: string;
	/** The API this Worker fronts, so tokens from differently configured Workers do not mix. */
	aud: string;
	iat: number;
	exp: number;
}

async function signSessionToken(
	env: Env,
	upstream: Upstream,
	times: { iat: number; exp: number },
): Promise<string> {
	const claims: SessionClaims = { iss: SESSION_ISSUER, aud: upstream.baseUrl, ...times };
	const header = base64UrlEncode(new TextEncoder().encode(JSON.stringify({ alg: "HS256", typ: "JWT" })));
	const payload = base64UrlEncode(new TextEncoder().encode(JSON.stringify(claims)));
	const signature = await crypto.subtle.sign(
		"HMAC",
		await sessionKey(env, upstream),
		new TextEncoder().encode(`${header}.${payload}`),
	);
	return `${header}.${payload}.${base64UrlEncode(new Uint8Array(signature))}`;
}

async function verifySessionToken(env: Env, upstream: Upstream, token: string): Promise<boolean> {
	const parts = token.split(".");
	if (parts.length !== 3) {
		return false;
	}
	const [header, payload, signature] = parts;

	try {
		const { alg } = JSON.parse(new TextDecoder().decode(base64UrlDecode(header))) as { alg?: unknown };
		if (alg !== "HS256") {
			return false;
		}

		const signatureIsValid = await crypto.subtle.verify(
			"HMAC",
			await sessionKey(env, upstream),
			base64UrlDecode(signature),
			new TextEncoder().encode(`${header}.${payload}`),
		);
		if (!signatureIsValid) {
			return false;
		}

		const claims = JSON.parse(new TextDecoder().decode(base64UrlDecode(payload))) as Partial<SessionClaims>;
		const now = Math.floor(Date.now() / 1000);
		return (
			claims.iss === SESSION_ISSUER &&
			claims.aud === upstream.baseUrl &&
			typeof claims.exp === "number" &&
			claims.exp > now
		);
	} catch {
		return false;
	}
}

/** The key session tokens are signed with. */
async function sessionKey(env: Env, upstream: Upstream): Promise<CryptoKey> {
	const secret =
		env.SESSION_SECRET || (upstream.kind === "rapidapi" ? upstream.key : env.MAGICBLOX_SECRET_KEY);
	if (!secret) {
		throw new Error("No secret is available to sign session tokens with");
	}
	// Hashing with a fixed label means the signing key is never the raw secret itself.
	const keyBytes = await crypto.subtle.digest(
		"SHA-256",
		new TextEncoder().encode(`magicblox-worker session key\n${secret}`),
	);
	return crypto.subtle.importKey("raw", keyBytes, { name: "HMAC", hash: "SHA-256" }, false, [
		"sign",
		"verify",
	]);
}

function base64UrlEncode(bytes: Uint8Array): string {
	let binary = "";
	for (const byte of bytes) {
		binary += String.fromCharCode(byte);
	}
	return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function base64UrlDecode(value: string): Uint8Array {
	const base64 = value.replace(/-/g, "+").replace(/_/g, "/");
	const binary = atob(base64.padEnd(Math.ceil(base64.length / 4) * 4, "="));
	const bytes = new Uint8Array(binary.length);
	for (let i = 0; i < binary.length; i++) {
		bytes[i] = binary.charCodeAt(i);
	}
	return bytes;
}

// ------------------------------------------------------------------ helpers

function json(body: unknown, status = 200, headers: Record<string, string> = {}): Response {
	return new Response(JSON.stringify(body), {
		status,
		headers: {
			"Content-Type": "application/json",
			"Cache-Control": "no-store",
			...headers,
		},
	});
}
