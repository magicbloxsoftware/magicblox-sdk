package com.magicblox.magicbloxreader.data.utils

data class Resource<out T>(val status: Status, val data: T?, val message: String?) {
    companion object {
        fun <T> success(data: T?): Resource<T> {
            return Resource(Status.SUCCESS, data, null)
        }

        fun <T> error(msg: String, data: T?): Resource<T> {
            return Resource(Status.ERROR, data, msg)
        }

        fun <T> networkError(msg: String,data: T?): Resource<T> {
            return Resource(Status.NETWORK_ERROR, data, msg)
        }
    }
}

/**
 * `true` if [Resource] status is [Status.SUCCESS] & holds non-null data.
 */
val Resource<*>.succeeded
    get() = status == Status.SUCCESS && data != null
