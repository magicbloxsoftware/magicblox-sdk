package com.magicblox.magicbloxreader.data.utils

import org.json.JSONObject
import retrofit2.HttpException
import java.io.IOException
import java.net.ConnectException
import java.net.SocketTimeoutException
import java.net.UnknownHostException

object ResponseHandler {

    fun <T : Any> handleSuccess(data: T?): Resource<T> {
        return Resource.success(data)
    }

    fun <T : Any> handleException(e: Exception): Resource<Nothing> {
        return when (e) {
            is HttpException -> {
                when {
                    e.code() == 504 -> Resource.networkError("No internet connection!", null)
                    e.code() == 500 -> Resource.error("Something went wrong!", null)
                    else -> Resource.error(getErrorMessage(e), null)
                }
            }
            is SocketTimeoutException,
            is UnknownHostException,
            is ConnectException -> Resource.networkError("No internet connection!", null)
            else -> Resource.error("Something went wrong!", null)
        }
    }

    private fun getErrorMessage(httpException: HttpException): String {
        var errorMessage = "Something went wrong!"
        try {
            val jObjError = JSONObject(httpException.response()!!.errorBody()!!.string())
            errorMessage = jObjError.optString("message", "Something went wrong!")
        } catch (e: IOException) {
            e.printStackTrace()
        } finally {
            return errorMessage
        }
    }
}