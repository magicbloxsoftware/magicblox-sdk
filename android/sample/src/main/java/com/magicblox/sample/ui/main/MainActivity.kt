package com.magicblox.sample.ui.main

import android.content.res.Configuration
import android.os.Bundle
import android.util.Log
import android.widget.Button
import android.widget.EditText
import android.widget.RadioButton
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import com.magicblox.magicbloxreader.MagicBloxReader
import com.magicblox.magicbloxreader.MagicBloxReaderConfig
import com.magicblox.magicbloxreader.MagicBloxReaderFactory
import com.magicblox.magicbloxreader.utils.OnPageChangeListener
import com.magicblox.magicbloxreader.utils.OnScreenOrientationChangeListener
import com.magicblox.sample.R
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * Opens a book in the MagicBlox reader.
 *
 * This sample can load the book in two ways:
 *
 *  1. Worker (recommended): enter the address of your MagicBlox Worker, for
 *     example the one from /worker of this repository. The reader gets a session
 *     token and the book from it; no MagicBlox credentials or tokens are in the app.
 *  2. Access token: paste a token from MagicBlox's /authentication endpoint. The
 *     reader then calls the MagicBlox API directly. Handy for a quick test.
 */
class MainActivity : AppCompatActivity() {

    private lateinit var bookIdInput: EditText
    private lateinit var workerUrlInput: EditText
    private lateinit var accessTokenInput: EditText
    private lateinit var devButton: RadioButton

    private var magicBloxReader: MagicBloxReader? = null

    private var isTryNextClicked = false
    private var isTryPrevClicked = false
    private var isOrientationClicked = false

    private var isFirstPageDisplayed = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        bookIdInput = findViewById(R.id.book_id_input)
        workerUrlInput = findViewById(R.id.worker_url_input)
        accessTokenInput = findViewById(R.id.access_token_input)
        devButton = findViewById(R.id.dev_button)

        workerUrlInput.setText(DEFAULT_WORKER_URL)
        readLaunchExtras()

        findViewById<Button>(R.id.btnStart).setOnClickListener {
            startReading()
        }

        findViewById<Button>(R.id.btnNext).setOnClickListener {
            isTryNextClicked = true
            if (startReading()) showNextAction()
        }

        findViewById<Button>(R.id.btnPrev).setOnClickListener {
            isTryPrevClicked = true
            if (startReading()) showPrevAction()
        }

        findViewById<Button>(R.id.btnOrientation).setOnClickListener {
            isOrientationClicked = true
            startReading()
        }
    }

    /**
     * Fills the inputs from intent extras, which is how `./run.sh android` points
     * the sample at your local Worker:
     *
     *   adb shell am start -n com.magicblox.sample/.ui.main.MainActivity \
     *       --es worker_url http://localhost:8787 --ei book_id 578 --ez dev_mode false
     */
    private fun readLaunchExtras() {
        intent.getStringExtra(EXTRA_WORKER_URL)?.let { workerUrlInput.setText(it) }
        intent.getStringExtra(EXTRA_ACCESS_TOKEN)?.let { accessTokenInput.setText(it) }
        if (intent.hasExtra(EXTRA_BOOK_ID)) {
            bookIdInput.setText(intent.getIntExtra(EXTRA_BOOK_ID, 0).toString())
        }
        if (intent.getBooleanExtra(EXTRA_DEV_MODE, false)) {
            devButton.isChecked = true
        }
    }

    /** Opens the reader. Returns false when the inputs are incomplete. */
    private fun startReading(): Boolean {
        val bookId = bookIdInput.text.toString().toIntOrNull()
        val workerUrl = workerUrlInput.text.toString().trim()
        val accessToken = accessTokenInput.text.toString().trim()

        if (bookId == null || (workerUrl.isEmpty() && accessToken.isEmpty())) {
            Toast.makeText(
                this,
                "Enter a book ID and either a Worker URL or an access token",
                Toast.LENGTH_LONG
            ).show()
            resetFlags()
            return false
        }

        isFirstPageDisplayed = false

        val config = MagicBloxReaderConfig.Builder()
            .withDevMode(devButton.isChecked)
            .withReversedOrder(isTryPrevClicked)

        if (accessToken.isNotEmpty()) {
            config.withAccessToken(accessToken)
        } else {
            config.withWorkerUrl(workerUrl)
            // Send whatever your Worker checks before it hands out a session token, e.g.:
            // config.withTokenRequestHeader("Authorization", "Bearer $sessionToken")
        }

        if (isOrientationClicked)
            config.withOrientation(Configuration.ORIENTATION_LANDSCAPE)

        val reader = MagicBloxReaderFactory(this).getClient(config.build())
        magicBloxReader = reader

        reader.apply {
            show(bookId)

            setOnPageChangeListener(object : OnPageChangeListener {
                override fun onPageDisplayed(index: Int) {
                    isFirstPageDisplayed = true
                    Log.d("MagicBlox Reader", "Showing Page $index")
                }

                override fun onBookClosed() {
                    resetFlags()
                }
            })

            setOnScreenOrientationChangeListener(object : OnScreenOrientationChangeListener {
                override fun onScreenOrientationChanged(newOrientation: Int) {
                    if (newOrientation == Configuration.ORIENTATION_LANDSCAPE)
                        Log.d("MagicBlox Reader", "Current orientation is LANDSCAPE")
                    else
                        Log.d("MagicBlox Reader", "Current orientation is PORTRAIT")
                }
            })
        }
        return true
    }

    private fun resetFlags() {
        isTryNextClicked = false
        isTryPrevClicked = false
        isOrientationClicked = false
    }

    /** Turns to the next page every 5 seconds until the book ends or is closed. */
    private fun showNextAction() {
        lifecycleScope.launch {
            do {
                while (!isFirstPageDisplayed && isTryNextClicked) {
                    delay(1000)
                }
                delay(5000)
            } while (isTryNextClicked && magicBloxReader?.goNext() == true)
        }
    }

    /** Turns to the previous page every 5 seconds until the start or the book is closed. */
    private fun showPrevAction() {
        lifecycleScope.launch {
            do {
                while (!isFirstPageDisplayed && isTryPrevClicked) {
                    delay(1000)
                }
                delay(5000)
            } while (isTryPrevClicked && magicBloxReader?.goPrev() == true)
        }
    }

    companion object {
        // Put your Worker's address here to have it filled in when the app starts,
        // e.g. "https://<your-worker>.workers.dev".
        private const val DEFAULT_WORKER_URL = ""

        private const val EXTRA_WORKER_URL = "worker_url"
        private const val EXTRA_ACCESS_TOKEN = "access_token"
        private const val EXTRA_BOOK_ID = "book_id"
        private const val EXTRA_DEV_MODE = "dev_mode"
    }
}
