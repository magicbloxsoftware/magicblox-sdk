package com.magicblox.magicbloxreader.ui.reader

import android.animation.Animator
import android.animation.ObjectAnimator
import android.app.Activity
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.os.Bundle
import android.os.CountDownTimer
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.ImageButton
import android.widget.ProgressBar
import androidx.appcompat.app.AlertDialog
import androidx.lifecycle.Observer
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.lifecycleScope
import androidx.viewpager.widget.ViewPager
import com.magicblox.magicbloxreader.MagicBloxReaderConfig
import com.magicblox.magicbloxreader.MagicBloxReaderImp
import com.magicblox.magicbloxreader.R
import com.magicblox.magicbloxreader.base.BaseActivity
import com.magicblox.magicbloxreader.data.models.Book
import com.magicblox.magicbloxreader.utils.*
import com.magicblox.magicbloxreader.utils.toPx
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.ceil

class ReaderActivity : BaseActivity(), Animator.AnimatorListener {

    // Created on first use, which is after the config has been read from the intent.
    private val viewModel: ReaderViewModel by lazy {
        ViewModelProvider(this, ReaderViewModelFactory(config))[ReaderViewModel::class.java]
    }

    private lateinit var viewPager: ViewPager
    private lateinit var progressBar: ProgressBar
    private lateinit var closeButton: ImageButton
    private lateinit var prevButton: ImageButton
    private lateinit var nextButton: ImageButton

    private var bookId = 0
    private var config = MagicBloxReaderConfig.Builder().build()

    private var book: Book? = null

    private var currentPage = -1
    private var currentPosition = -1

    private var remainingDelayTime = 0L

    private lateinit var closeBtnFadeInAnimator: ObjectAnimator
    private lateinit var closeBtnFadeOutAnimator: ObjectAnimator

    private lateinit var nextBtnFadeInAnimator: ObjectAnimator
    private lateinit var nextBtnFadeOutAnimator: ObjectAnimator

    private lateinit var prevBtnFadeInAnimator: ObjectAnimator
    private lateinit var prevBtnFadeOutAnimator: ObjectAnimator

    private val adapter: ViewPagerAdapter by lazy {
        ViewPagerAdapter(this@ReaderActivity, viewPager)
    }

    private val timer: CountDownTimer by lazy {
        object : CountDownTimer(config.delay, 1000) {
            override fun onTick(remaining: Long) {
                remainingDelayTime = remaining
            }

            override fun onFinish() {
                remainingDelayTime = 0L
                fadeOut()
            }
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.apply {
            putSerializable(KEY_CONFIG, config)
            putInt(KEY_PAGE, currentPage)
            putInt(KEY_POSITION, currentPosition)
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        adapter.notifyDataSetChanged()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(null)
        MagicBloxReaderImp.updateActivityReference(this)
        setContentView(R.layout.activity_reader)
        viewPager = findViewById(R.id.view_pager)
        progressBar = findViewById(R.id.progress_bar)
        closeButton = findViewById(R.id.close_button)
        prevButton = findViewById(R.id.prev_button)
        nextButton = findViewById(R.id.next_button)
        getIntentExtras()
        setupAnimators()
        setupClickListeners()
        subscribeToLiveData()

        savedInstanceState?.let {
            config = it.getSerializable(KEY_CONFIG) as MagicBloxReaderConfig
            currentPage = it.getInt(KEY_PAGE)
            currentPosition = it.getInt(KEY_POSITION)
        }

        viewModel.getBook(bookId)
    }

    override fun onResume() {
        super.onResume()
        val orientation = resources.configuration.orientation
        if (orientation == Configuration.ORIENTATION_LANDSCAPE) {
            window.addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
        }
        viewModel.setOrientation(orientation)

        lifecycleScope.launch(Dispatchers.Main) {
            viewPager.visibility = View.INVISIBLE
            delay(500)
            viewPager.visibility = View.VISIBLE
        }
    }

    override fun onDestroy() {
        onPageChangeListener?.onBookClosed()
        super.onDestroy()
    }

    private fun getIntentExtras() {
        with(intent) {
            bookId = getIntExtra(EXTRA_BOOK_ID, 0)
            config = extras?.getSerializable(EXTRA_CONFIG) as MagicBloxReaderConfig
        }

        if (config.orientation == Configuration.ORIENTATION_LANDSCAPE)
            this.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        else if (config.orientation == Configuration.ORIENTATION_PORTRAIT)
            this.requestedOrientation =  ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
    }

    private fun subscribeToLiveData() {
        viewModel.showError.observe(this, {
            handleErrorRetrieving()
        })

        viewModel.showLoading.observe(this, { visible ->
            if (visible)
                progressBar.visibility = View.VISIBLE
        })

        viewModel.book.observe(this, { book ->
            book?.let {
                this.book = book
                setupViewPager()
            }
        })

        viewModel.orientationChanged.observe(this, Observer { orientation ->
            onScreenOrientationChangeListener?.onScreenOrientationChanged(orientation)
        })
    }

    private fun handleErrorRetrieving() {
        progressBar.visibility = View.GONE
        AlertDialog.Builder(this)
            .setCancelable(false)
            .setTitle(getString(R.string.error_message_title))
            .setMessage(getString(R.string.error_message_hint))
            .setPositiveButton(getString(R.string.ok)) { _, _ -> finish()}
            .show()
    }

    private fun setupViewPager() {
        lifecycleScope.launch(Dispatchers.Main) {
            viewPager.apply {
                offscreenPageLimit = 3
                pageMargin = toPx(10f).toInt()
                adapter = initAdapter()
                currentItem = calculateCurrentItem()

                onPageChangeListener?.onPageDisplayed(currentItem)
                addOnPageChangeListener(object: ViewPager.OnPageChangeListener {
                    override fun onPageScrolled(
                        position: Int,
                        positionOffset: Float,
                        positionOffsetPixels: Int
                    ) {}

                    override fun onPageSelected(position: Int) {
                        if (currentPosition != position) {
                            currentPosition = position
                            currentPage = convertPositionToPage(position, currentPage == position * 2 )
                            onPageChangeListener?.onPageDisplayed(position)
                            this@ReaderActivity.adapter.resetGestureViewState(position)
                        }
                        prevButton.visibility = if (currentItem == 0) View.GONE else View.VISIBLE
                        nextButton.visibility = if (currentItem == (adapter?.count ?: 1) - 1) View.GONE else View.VISIBLE
                    }

                    override fun onPageScrollStateChanged(state: Int) {}
                })
            }
        }


    }

    private fun initAdapter(): ViewPagerAdapter {
        return adapter.apply {
            setData(book?.pages ?: arrayListOf())
            setOnFirstPageLoaded { count ->
                progressBar.visibility = View.INVISIBLE
                closeButton.visibility = View.VISIBLE
                prevButton.visibility = if (currentPosition == 0) View.GONE else View.VISIBLE
                nextButton.visibility = if (currentPosition == count - 1) View.GONE else View.VISIBLE
                startFadingTimer()
            }
        }
    }

    private fun calculateCurrentItem(): Int {
        if (currentPage == -1) {
            currentPage = if (config.isReversed)
                book?.pages?.lastIndex ?: 0
            else
                0
        }

        currentPosition = if (resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE)
           ceil(currentPage.toDouble() / 2 ).toInt()
        else currentPage

        return currentPosition
    }

    fun goNext(): Boolean {
        if (book?.pages != null && viewPager.currentItem < book!!.pages!!.size - 1) {
            viewPager.currentItem += 1
            return true
        }
        return false
    }

    fun goPrev(): Boolean {
        if (book?.pages != null && viewPager.currentItem > 0) {
            viewPager.currentItem -= 1
            return true
        }
        return false
    }

    private fun setupAnimators() {
        closeBtnFadeInAnimator = animateView(closeButton, true)
        closeBtnFadeOutAnimator = animateView(closeButton, false)

        nextBtnFadeInAnimator = animateView(nextButton, true)
        nextBtnFadeOutAnimator = animateView(nextButton, false)

        prevBtnFadeInAnimator = animateView(prevButton, true)
        prevBtnFadeOutAnimator = animateView(prevButton, false)
    }

    private fun animateView(view: View, fadeIn: Boolean) =
        ObjectAnimator.ofFloat(
            view,
            "alpha",
            if (fadeIn) 0.0f else 1.0f,
            if (fadeIn) 1.0f else 0.0f
        ).apply {
            duration = if (fadeIn) 500 else config.fadeoutTime
            addListener(this@ReaderActivity)
        }

    private fun setupClickListeners() {
        closeButton.apply {
            isEnabled = true
            setOnClickListener {
                fadeIn()
                finish()
            }
        }
        nextButton.apply {
            isEnabled = true
            setOnClickListener {
                fadeIn()
                goNext()
            }
        }
        prevButton.apply {
            isEnabled = true
            setOnClickListener {
                fadeIn()
                goPrev()
            }
        }
    }

    private fun clearClickListeners() {
        closeButton.apply {
            setOnClickListener {}
            isEnabled = false
        }
        nextButton.apply {
            setOnClickListener {}
            isEnabled = false
        }
        prevButton.apply {
            setOnClickListener {}
            isEnabled = false
        }
    }

    override fun onSingleTapConfirmed(event: MotionEvent): Boolean {
        fadeIn()
        return super.onSingleTapConfirmed(event)
    }

    override fun onAnimationStart(animation: Animator) {
        if (remainingDelayTime > 0L)
            setupClickListeners()
    }

    override fun onAnimationEnd(animation: Animator) {
        if (remainingDelayTime == 0L)
            clearClickListeners()
    }

    override fun onAnimationCancel(animation: Animator) {}

    override fun onAnimationRepeat(animation: Animator) {}

    private fun startFadingTimer() {
        remainingDelayTime = config.delay
        timer.start()
    }

    private fun restartFadingTimer() {
        timer.cancel()
        startFadingTimer()
    }

    private fun fadeIn() {
        if (remainingDelayTime > 0) {
            restartFadingTimer()
            return
        }

        startFadingTimer()
        closeBtnFadeInAnimator.start()
        nextBtnFadeInAnimator.start()
        prevBtnFadeInAnimator.start()

    }

    private fun fadeOut() {
        closeBtnFadeOutAnimator.start()
        nextBtnFadeOutAnimator.start()
        prevBtnFadeOutAnimator.start()
    }

    companion object {
        private const val EXTRA_CONFIG = "extra_config"
        private const val EXTRA_BOOK_ID = "extra_nid"

        private const val KEY_CONFIG = "key_config"
        private const val KEY_PAGE = "key_page"
        private const val KEY_POSITION = "key_position"

        fun newInstance(activity: Activity, config: MagicBloxReaderConfig, bookId: Int) {
            val intent = Intent(activity, ReaderActivity::class.java).apply {
                putExtra(EXTRA_BOOK_ID, bookId)
                putExtras(Bundle().apply { putSerializable(EXTRA_CONFIG, config) })
            }
            activity.startActivity(intent)
        }

        private var onPageChangeListener: OnPageChangeListener? = null
        private var onScreenOrientationChangeListener: OnScreenOrientationChangeListener? = null

        fun setOnPageChangeListener(listener: OnPageChangeListener) {
            onPageChangeListener = listener
        }

        fun setOnScreenOrientationChangeListener(listener: OnScreenOrientationChangeListener) {
            onScreenOrientationChangeListener = listener
        }
    }
}