package com.magicblox.magicbloxreader.data.models

import com.google.gson.annotations.SerializedName

class Book {
    @SerializedName("nid")
    var id: Int? = null
    var coverImage: String? = null
    var pages: ArrayList<Page>? = null
}