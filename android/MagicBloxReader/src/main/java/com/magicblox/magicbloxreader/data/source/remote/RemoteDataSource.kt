package com.magicblox.magicbloxreader.data.source.remote

import com.magicblox.magicbloxreader.data.models.Book
import com.magicblox.magicbloxreader.data.utils.Resource

interface RemoteDataSource {

    suspend fun getBook(id: Int): Resource<Book>
}