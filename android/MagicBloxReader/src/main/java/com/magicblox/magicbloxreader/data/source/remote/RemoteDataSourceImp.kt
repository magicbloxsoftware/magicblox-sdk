package com.magicblox.magicbloxreader.data.source.remote

import com.magicblox.magicbloxreader.data.models.Book
import com.magicblox.magicbloxreader.data.utils.Resource
import com.magicblox.magicbloxreader.data.utils.ResponseHandler

class RemoteDataSourceImp(private val apiServices: APIServices): RemoteDataSource {

    override suspend fun getBook(id: Int): Resource<Book> {
        return try {
            ResponseHandler.handleSuccess(apiServices.getBook(id).first())
        } catch (e: Exception) {
            ResponseHandler.handleException<Exception>(e)
        }
    }
}