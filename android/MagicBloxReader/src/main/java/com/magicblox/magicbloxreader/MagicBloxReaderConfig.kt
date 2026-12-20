package com.magicblox.magicbloxreader

import java.io.Serializable

class MagicBloxReaderConfig(builder: Builder) : Serializable {
    var accessToken: String = ""
    var workerUrl: String = ""
    var workerToken: String = ""
    var tokenRequestHeaders: HashMap<String, String> = hashMapOf()
    var devModeEnabled: Boolean = false
    var delay: Long = 10000 //In ms
    var fadeoutTime: Long = 500 //In ms
    var isReversed: Boolean = false
    var orientation: Int = -1

    init {
        this.accessToken = builder.accessToken
        this.workerUrl = builder.workerUrl
        this.workerToken = builder.workerToken
        this.tokenRequestHeaders = HashMap(builder.tokenRequestHeaders)
        this.devModeEnabled = builder.devModeEnabled
        this.delay = builder.delay
        this.fadeoutTime = builder.fadeoutTime
        this.isReversed = builder.isReversed
        this.orientation = builder.orientation
    }

    class Builder : Serializable {
        internal var accessToken: String = ""
        internal var workerUrl: String = ""
        internal var workerToken: String = ""
        internal var tokenRequestHeaders: HashMap<String, String> = hashMapOf()
        internal var devModeEnabled: Boolean = false
        internal var delay: Long = 10000 //In ms
        internal var fadeoutTime: Long = 500 //In ms
        internal var isReversed: Boolean = false
        internal var orientation: Int = -1

        fun withAccessToken(token: String): Builder {
            this.accessToken = token
            return this
        }

        /**
         * Use instead of [withAccessToken] to keep MagicBlox credentials and tokens
         * out of the app: the reader goes through your MagicBlox Worker (see
         * `/worker` in the SDK repository).
         *
         * [url] is the Worker's address, e.g. `https://<name>.workers.dev`. The
         * reader gets a 30-minute session token from its `/token` route and loads
         * the book from its `/book` route. When the Worker rejects the session
         * token, the reader asks for a new one and tries again.
         */
        fun withWorkerUrl(url: String): Builder {
            this.workerUrl = url
            return this
        }

        /**
         * A session token your app already got from the Worker's `/token` route.
         * Optional: without it the reader gets one itself.
         */
        fun withWorkerToken(token: String): Builder {
            this.workerToken = token
            return this
        }

        /**
         * Adds a header to the reader's `/token` requests, e.g. your user's session
         * in `Authorization`, so the Worker can decide who gets a token.
         */
        fun withTokenRequestHeader(name: String, value: String): Builder {
            this.tokenRequestHeaders[name] = value
            return this
        }

        fun withDevMode(enabled: Boolean): Builder {
            this.devModeEnabled = enabled
            return this
        }

        fun withDelay(time: Long): Builder {
            this.delay = time
            return this
        }

        fun withFadeout(time: Long): Builder {
            this.fadeoutTime = time
            return this
        }

        fun withReversedOrder(reversed: Boolean): Builder {
            this.isReversed = reversed
            return this
        }

        fun withOrientation(orientation: Int) : Builder {
            this.orientation = orientation
            return this
        }

        fun build(): MagicBloxReaderConfig {
            return MagicBloxReaderConfig(this)
        }
    }
}
