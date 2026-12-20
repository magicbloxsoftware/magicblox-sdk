package com.magicblox.magicbloxreader.data.source.remote

import com.magicblox.magicbloxreader.MagicBloxReaderConfig
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.util.concurrent.TimeUnit

/**
 * Supplies the token for API calls.
 *
 * Without a Worker it is the MagicBlox access token from the config. With a
 * Worker (see `/worker` in the SDK repository) it is a session token: the one
 * from the config, or one fetched from the Worker's `/token` route.
 */
internal class AccessTokenProvider(private val config: MagicBloxReaderConfig) {

    /** True when the reader goes through a Worker and can ask it for a new token. */
    val usesWorker: Boolean = config.workerUrl.isNotEmpty()

    private var cachedToken: String? =
        (if (usesWorker) config.workerToken else config.accessToken).takeIf { it.isNotEmpty() }

    private val client: OkHttpClient by lazy {
        OkHttpClient.Builder()
            .connectTimeout(30, TimeUnit.SECONDS)
            .readTimeout(30, TimeUnit.SECONDS)
            .build()
    }

    /**
     * Returns the token, fetching a session token first if needed. Blocks while
     * it fetches, so it must not be called on the main thread.
     */
    @Synchronized
    @Throws(IOException::class)
    fun get(): String {
        cachedToken?.let { return it }

        if (!usesWorker) {
            throw IOException("MagicBloxReaderConfig has neither an access token nor a Worker URL")
        }

        val token = fetchSessionToken()
        cachedToken = token
        return token
    }

    /**
     * Forgets [rejectedToken] so that the next [get] asks the Worker for a new
     * session token. Session tokens last 30 minutes.
     */
    @Synchronized
    fun invalidate(rejectedToken: String?) {
        if (rejectedToken == null || rejectedToken == cachedToken) {
            cachedToken = null
        }
    }

    private fun fetchSessionToken(): String {
        val request = try {
            Request.Builder()
                .url(workerBaseUrl(config.workerUrl) + "token")
                .post(ByteArray(0).toRequestBody())
                .header("Accept", "application/json")
                .apply {
                    config.tokenRequestHeaders.forEach { (name, value) -> header(name, value) }
                }
                .build()
        } catch (e: IllegalArgumentException) {
            throw IOException("Invalid Worker URL or header: ${e.message}", e)
        }

        return client.newCall(request).execute().use { response ->
            if (response.code != 200) {
                throw IOException("The Worker's /token route responded ${response.code}")
            }

            val body = response.body?.string().orEmpty()
            val token = try {
                JSONObject(body).optString("accessToken")
            } catch (e: JSONException) {
                ""
            }
            if (token.isEmpty()) {
                throw IOException("The Worker's /token response did not contain an accessToken")
            }
            token
        }
    }
}
