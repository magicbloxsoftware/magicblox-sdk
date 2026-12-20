package com.magicblox.magicbloxreader.data.source.remote

import com.magicblox.magicbloxreader.data.models.Book
import com.magicblox.magicbloxreader.data.utils.Resource
import retrofit2.http.GET
import retrofit2.http.Query

interface APIServices {

    @GET("book")
    suspend fun getBook(@Query("nid") bookId: Int): ArrayList<Book>
}