package com.magicblox.magicbloxreader.base

import android.util.Log
import android.view.MotionEvent
import androidx.appcompat.app.AppCompatActivity
import com.magicblox.magicbloxreader.gestures.GestureController

open class BaseActivity : AppCompatActivity(), GestureController.OnGestureListener {

    override fun onDown(event: MotionEvent) {}

    override fun onUpOrCancel(event: MotionEvent) {}

    override fun onSingleTapUp(event: MotionEvent) = false

    override fun onLongPress(event: MotionEvent) {}

    override fun onDoubleTap(event: MotionEvent) = false

    override fun onSingleTapConfirmed(event: MotionEvent): Boolean {
        Log.d( BaseActivity::class.java.simpleName, "onSingleTapConfirmed")
        return true
    }
}