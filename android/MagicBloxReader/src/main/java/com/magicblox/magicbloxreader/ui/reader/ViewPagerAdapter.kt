package com.magicblox.magicbloxreader.ui.reader

import android.content.Context
import android.content.res.Configuration
import android.graphics.drawable.Drawable
import android.os.Handler
import android.os.Looper
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.ProgressBar
import android.widget.TextView
import androidx.viewpager.widget.PagerAdapter
import androidx.viewpager.widget.ViewPager
import com.magicblox.magicbloxreader.gestures.GestureController
import com.magicblox.magicbloxreader.gestures.State
import com.magicblox.magicbloxreader.gestures.views.GestureFrameLayout
import com.magicblox.magicbloxreader.R
import com.magicblox.magicbloxreader.base.BaseActivity
import com.magicblox.magicbloxreader.data.models.Page
import com.squareup.picasso.Callback
import com.squareup.picasso.MemoryPolicy
import com.squareup.picasso.NetworkPolicy
import com.squareup.picasso.Picasso
import java.util.*

class ViewPagerAdapter(
    private val activity: BaseActivity,
    private val viewPager: ViewPager,
) : PagerAdapter() {

    private var data: ArrayList<Page> = arrayListOf()
    private var onFirstPageLoaded: ((count: Int) -> Unit)? = null

    private var listeners: Array<GestureController.OnStateChangeListener?>
    private var gestureViewArray: Array<GestureFrameLayout?>

    private var isFirstPageLoaded = false

    init {
        listeners = Array(count) { null }
        gestureViewArray = Array(count) { null }
    }

    fun setData(data: ArrayList<Page>) {
        this.data = data
        notifyDataSetChanged()

        listeners = Array(count) { null }
        gestureViewArray = Array(count) { null }
    }

    fun setOnFirstPageLoaded(callback: (count: Int) -> Unit) {
        this.onFirstPageLoaded = callback
        notifyDataSetChanged()
    }

    override fun getCount(): Int {
        val orientation = activity.resources.configuration.orientation
        return if (orientation == Configuration.ORIENTATION_LANDSCAPE)
            data.size / 2 + 1
        else
            data.size
    }

    override fun isViewFromObject(view: View, `object`: Any) =
        view === `object` as FrameLayout

    override fun instantiateItem(container: ViewGroup, position: Int): Any {
        val layoutInflater: LayoutInflater = activity.getSystemService(Context.LAYOUT_INFLATER_SERVICE) as LayoutInflater
        val root = layoutInflater.inflate(R.layout.image_viewer, container, false)

        setupGestureView(position, root)
        createViewHolder(position, root)
        Objects.requireNonNull(container).addView(root)

        return root
    }

    override fun destroyItem(container: ViewGroup, position: Int, `object`: Any) {
        container.removeView(`object` as FrameLayout)
        try {
            listeners[position]?.let {
                gestureViewArray[position]?.controller?.removeOnStateChangeListener(it)
            }
        } catch (e: Exception) {}

    }

    private fun setupGestureView(position: Int, root: View) {
        val gestureView = root.findViewById<View>(R.id.gesture_view) as GestureFrameLayout

        gestureView.controller.apply {
            settings.apply {
                maxZoom = 4f
                doubleTapZoom = 4f
                isPanEnabled = false
                isZoomEnabled = true
                isDoubleTapEnabled = true
                isRotationEnabled = false
                isRestrictRotation = false
                overzoomFactor = 4f
            }

            setOnGesturesListener(activity)

            val gestureListener = object : GestureController.OnStateChangeListener {
                override fun onStateChanged(state: State?) {
                    gestureView.controller.settings.isPanEnabled = state?.zoom != 1f
                }

                override fun onStateReset(oldState: State?, newState: State?) { }
            }

            addOnStateChangeListener(gestureListener)
            enableScrollInViewPager(viewPager)

            try {
                listeners[position] = gestureListener
                gestureViewArray[position] = gestureView
            } catch (e: Exception) {}
        }

    }

    private fun createViewHolder(position: Int, root: View) {
        val orientation = activity.resources.configuration.orientation
        if (orientation == Configuration.ORIENTATION_LANDSCAPE)
            landscapeView(position, root)
        else if (orientation == Configuration.ORIENTATION_PORTRAIT)
            portraitView(position, root)
    }

    private fun portraitView(position: Int, root: View) {
        val imageView = root.findViewById<View>(R.id.current_page) as ImageView
        val progressBar = root.findViewById<View>(R.id.progress) as ProgressBar
        val retryBtn = root.findViewById<View>(R.id.retry_button) as TextView

        if (isFirstPageLoaded)
            progressBar.visibility = View.VISIBLE

        loadImage(imageView, retryBtn, progressBar, data[position].contentImg)
    }

    private fun landscapeView(position: Int, root: View) {

        if (position == 0 || (data.size % 2 == 0 && position == count - 1)) {
            val centeredPage = root.findViewById<View>(R.id.centered_page) as ImageView
            val centeredProgressBar = root.findViewById<View>(R.id.centered_progress) as ProgressBar
            val centeredRetryBtn = root.findViewById<View>(R.id.centered_retry_button) as TextView

            if (isFirstPageLoaded)
                centeredProgressBar.visibility = View.VISIBLE

            loadImage(
                centeredPage,
                centeredRetryBtn,
                centeredProgressBar,
                data[if (position == 0) 0 else data.lastIndex].contentImg
            )

        } else {
            val leftPage = root.findViewById<View>(R.id.left_page) as ImageView
            val rightPage = root.findViewById<View>(R.id.right_page) as ImageView
            val leftProgressBar = root.findViewById<View>(R.id.left_progress) as ProgressBar
            val rightProgressBar = root.findViewById<View>(R.id.right_progress) as ProgressBar
            val leftRetryBtn = root.findViewById<View>(R.id.left_retry_button) as TextView
            val rightRetryBtn = root.findViewById<View>(R.id.right_retry_button) as TextView

            if (isFirstPageLoaded) {
                leftProgressBar.visibility = View.VISIBLE
                rightProgressBar.visibility = View.VISIBLE
            }

            loadImage(leftPage, leftRetryBtn, leftProgressBar, data[position * 2 - 1].contentImg)
            loadImage(rightPage, rightRetryBtn, rightProgressBar, data[position * 2].contentImg)
        }
    }

    private fun loadImage(
        targetView: ImageView,
        retryBtn: TextView,
        progressBar: ProgressBar,
        imageUrl: String?
    ) {
        Picasso.get()
            .load(imageUrl)
            .memoryPolicy(MemoryPolicy.NO_CACHE, MemoryPolicy.NO_STORE)
            .networkPolicy(NetworkPolicy.NO_CACHE, NetworkPolicy.NO_STORE)
            .into(targetView, object : Callback {
                override fun onSuccess() {
                    onPageLoaded(progressBar)
                }

                override fun onError(e: java.lang.Exception?) {
                    onPageLoaded(progressBar)
                    retryBtn.apply {
                        visibility = View.VISIBLE
                        setOnClickListener {
                            progressBar.visibility = View.VISIBLE
                            retryBtn.visibility = View.GONE
                            loadImage(targetView, retryBtn, progressBar, imageUrl)
                        }
                    }
                }
            })
    }

    private fun onPageLoaded(progressBar: ProgressBar) {
        if (!isFirstPageLoaded) {
            isFirstPageLoaded = true
            if (onFirstPageLoaded != null)
                onFirstPageLoaded!!(count)
        } else {
            progressBar.visibility = View.GONE
        }
    }

    fun resetGestureViewState(position: Int) {
        try {
            Handler(Looper.getMainLooper()).postDelayed({ gestureViewArray[position]?.controller?.resetState() }, 250)
        } catch (e: Exception) {}
    }
}