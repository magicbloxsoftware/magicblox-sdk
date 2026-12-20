package com.magicblox.magicbloxreader.data.source.remote

import com.magicblox.magicbloxreader.MagicBloxReaderConfig
import com.google.gson.GsonBuilder
import okhttp3.Authenticator
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Converter
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.util.concurrent.TimeUnit

internal const val DEV_BASE_URL = "https://api.magicblox.com/v1/"
internal const val PROD_BASE_URL = "https://api.magicblox.com/v1/"

/** A Worker's address in the form Retrofit needs: ending in exactly one slash. */
internal fun workerBaseUrl(workerUrl: String): String = workerUrl.trim().trimEnd('/') + "/"

private val httpLoggingInterceptor: HttpLoggingInterceptor
    get() = HttpLoggingInterceptor().apply {
        level = HttpLoggingInterceptor.Level.BODY
    }

/** Adds the token to every API request. Runs on OkHttp's own threads. */
private fun authInterceptor(tokenProvider: AccessTokenProvider): Interceptor =
    Interceptor { chain ->
        val request = chain.request().newBuilder()
            .header("Authorization", "Bearer ${tokenProvider.get()}")
            .header("Content-Type", "application/x-www-form-urlencoded")
            .build()
        chain.proceed(request)
    }

/**
 * Called when the Worker answers 401: its session token has expired (they last
 * 30 minutes) or was not accepted. Gets a new one and repeats the request once.
 */
private fun sessionAuthenticator(tokenProvider: AccessTokenProvider): Authenticator =
    Authenticator { _, response ->
        if (response.priorResponse != null) {
            // The new token was rejected too; give up.
            null
        } else {
            val rejected = response.request.header("Authorization")?.removePrefix("Bearer ")
            tokenProvider.invalidate(rejected)
            response.request.newBuilder()
                .header("Authorization", "Bearer ${tokenProvider.get()}")
                .build()
        }
    }

private fun okHttpClient(tokenProvider: AccessTokenProvider): OkHttpClient {
    val builder = OkHttpClient()
        .newBuilder()
        .connectTimeout(1, TimeUnit.MINUTES)
        .readTimeout(1, TimeUnit.MINUTES)
        .writeTimeout(1, TimeUnit.MINUTES)
        .addInterceptor(httpLoggingInterceptor)
        .addNetworkInterceptor(authInterceptor(tokenProvider))
    if (tokenProvider.usesWorker) {
        builder.authenticator(sessionAuthenticator(tokenProvider))
    }
    return builder.build()
}

private val gsonConverterFactory: Converter.Factory
    get() = GsonConverterFactory.create(GsonBuilder().create())

/**
 * The API the reader loads books from: your Worker when the config names one,
 * otherwise the MagicBlox API itself. Both serve the same `/book` route.
 */
internal fun apiServices(config: MagicBloxReaderConfig): APIServices {
    val tokenProvider = AccessTokenProvider(config)
    val baseUrl = when {
        tokenProvider.usesWorker -> workerBaseUrl(config.workerUrl)
        config.devModeEnabled -> DEV_BASE_URL
        else -> PROD_BASE_URL
    }
    return Retrofit
        .Builder()
        .client(okHttpClient(tokenProvider))
        .addConverterFactory(gsonConverterFactory)
        .baseUrl(baseUrl)
        .build()
        .create(APIServices::class.java)
}
