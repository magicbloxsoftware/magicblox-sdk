package com.magicblox.magicbloxreader

import com.magicblox.magicbloxreader.utils.OnPageChangeListener
import com.magicblox.magicbloxreader.utils.OnScreenOrientationChangeListener

interface MagicBloxReader {
    fun show(bookId: Int)
    fun goNext(): Boolean
    fun goPrev(): Boolean
    fun forceOrientation(orientation: Int)
    fun setOnPageChangeListener(listener: OnPageChangeListener)
    fun setOnScreenOrientationChangeListener(listener: OnScreenOrientationChangeListener)
}