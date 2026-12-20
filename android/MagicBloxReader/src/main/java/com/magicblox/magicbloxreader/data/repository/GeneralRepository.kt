package com.magicblox.magicbloxreader.data.repository

import com.magicblox.magicbloxreader.data.models.Book
import com.magicblox.magicbloxreader.data.source.remote.RemoteDataSource
import com.magicblox.magicbloxreader.data.utils.Resource

class GeneralRepository(private val remoteDataSource: RemoteDataSource) {

    suspend fun getBook(id: Int):Resource<Book> =
        remoteDataSource.getBook(id)
}