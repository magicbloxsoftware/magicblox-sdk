package com.magicblox.magicbloxreader

import android.app.Activity
import android.content.Context
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import com.magicblox.magicbloxreader.ui.reader.ReaderActivity
import com.magicblox.magicbloxreader.utils.OnPageChangeListener
import com.magicblox.magicbloxreader.utils.OnScreenOrientationChangeListener
import java.lang.Exception
import java.lang.ref.WeakReference

class MagicBloxReaderImp(
    private val context: Context,
    private val config: MagicBloxReaderConfig
) : MagicBloxReader {

    override fun show(bookId: Int) {
        ReaderActivity.newInstance(context as Activity, config, bookId)
    }

    override fun goNext() =
        readerActivityRef?.get()?.goNext() ?: throw Exception("Magic Blox Reader has not been initialized!")

    override fun goPrev() =
        readerActivityRef?.get()?.goPrev() ?: throw Exception("Magic Blox Reader has not been initialized!")

    override fun forceOrientation(orientation: Int) {
        readerActivityRef?.get()?.apply {
            requestedOrientation = if (orientation == Configuration.ORIENTATION_LANDSCAPE)
                ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
            else
                ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        } ?: throw Exception("Magic Blox Reader has not been initialized!")
    }

    override fun setOnPageChangeListener(listener: OnPageChangeListener) {
        ReaderActivity.setOnPageChangeListener(listener)
    }

    override fun setOnScreenOrientationChangeListener(listener: OnScreenOrientationChangeListener) {
        ReaderActivity.setOnScreenOrientationChangeListener(listener)
    }

    companion object {
        private var readerActivityRef: WeakReference<ReaderActivity>? = null

        fun updateActivityReference(activity: ReaderActivity) {
            readerActivityRef = WeakReference(activity)
        }
    }
}