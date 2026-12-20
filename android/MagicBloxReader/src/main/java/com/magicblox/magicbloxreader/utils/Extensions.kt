package com.magicblox.magicbloxreader.utils

import android.content.Context
import android.content.res.Configuration
import android.util.DisplayMetrics
import androidx.viewpager.widget.ViewPager
import kotlin.math.ceil

internal fun Context.toDp(px: Float): Float {
    return px / (resources.displayMetrics.densityDpi / DisplayMetrics.DENSITY_DEFAULT)
}

internal fun Context.toPx(dp: Float): Float {
    return dp * (resources.displayMetrics.densityDpi / DisplayMetrics.DENSITY_DEFAULT)
}

internal fun ViewPager.convertPositionToPage(position: Int, isEven: Boolean): Int {
    if (resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE)
        return if (isEven) position * 2 else (position * 2 - 1)
    return position
}