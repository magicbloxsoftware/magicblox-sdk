package com.magicblox.magicbloxreader

import android.content.Context

class MagicBloxReaderFactory(private val context: Context) {

    fun getClient(config: MagicBloxReaderConfig): MagicBloxReader {
        return MagicBloxReaderImp(context, config)
    }
}