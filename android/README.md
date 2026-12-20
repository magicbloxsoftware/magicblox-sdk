# magicblox-android

The MagicBlox reader for Android. This library is designed to work with the MagicBlox [API](https://api.magicblox.com/v1/docs/).



## Requirements

- Android 5.0 (API 21) or newer
- Your app compiles with SDK 35 or newer
- A MagicBlox Worker, or an access token. See [Connecting to MagicBlox](#connecting-to-magicblox).



## Installation

Add the dependency to `build.gradle` inside the app module:

        dependencies {
            ...
            implementation 'io.github.magicbloxsoftware:magicbloxreader:2.0.0'
        }

It is served by Maven Central (`mavenCentral()`), which Android projects already use. The library declares the INTERNET permission itself.



## Connecting to MagicBlox

There are two ways for the reader to load a book.

#### Through your Worker (recommended)

Deploy the [`worker`](../worker) from this repository and give the reader its address. The reader gets a 30-minute session token from the Worker's `/token` route, loads the book from its `/book` route, and asks for a new session token when the old one is rejected. No MagicBlox credential or MagicBlox token is in the app.

        val config = MagicBloxReaderConfig.Builder()
            .withWorkerUrl("https://<your-worker>.workers.dev")
            // Sent with the reader's /token requests; whatever your Worker checks:
            .withTokenRequestHeader("Authorization", "Bearer $userSignIn")
            .build()

        val magicBloxReader = MagicBloxReaderFactory(this).getClient(config)

If your app already has a session token from the Worker, add `.withWorkerToken(token)` and the reader uses it instead of fetching its own.

`withDevMode` has no effect here: the Worker decides which MagicBlox API it uses.

#### With an access token

If you have a token from MagicBlox's [`/authentication`](https://api.magicblox.com/v1/docs/#/authentication) endpoint, pass it with `withAccessToken(...)`, as shown under Usage. The reader then calls the MagicBlox API itself. Get that token on a server; do not call `/authentication` from the app, because that would put your `secretKey` inside the APK, where it can be read out.



## Usage

#### Initialize MagicBlox Reader 

- Initialize the reader in your activity as following:

        val config = MagicBloxReaderConfig.Builder()
            .withAccessToken("production-access-token")
            .build()

        val magicBloxReader = MagicBloxReaderFactory(this).getClient(config)
        
#### Start the reader on a specific orientation

- To start the reader on landscape mode, just add `withOrientation(Configuration.ORIENTATION_LANDSCAPE)`

        val config = MagicBloxReaderConfig.Builder()
                    .withAccessToken("production-access-token")
                    .withOrientation(Configuration.ORIENTATION_LANDSCAPE)   // For portrait mode use Configuration.ORIENTATION_PORTRAIT
                    .build()                       

#### Configure layout fading time

- To configure layout fading time, just add `withDelay(time_in_ms)` and `withFadeout(time_in_ms)`

        val config = MagicBloxReaderConfig.Builder()
                    .withAccessToken("production-access-token")
                    .withDelay(10000)       // Default: 10000 ms
                    .withFadeout(500)      // Default: 500 ms
                    .build()
                                                                         
#### Enable dev mode

- To make request to the dev environment, just add `withDevMode(true)`, and make sure you provide the correct `accessToken` for the environment (with a Worker, point the reader at your dev Worker instead):

        val config = MagicBloxReaderConfig.Builder()
                    .withAccessToken("dev-access-token")
                    .withDevMode(true)
                    .build()
                                      
#### View Book

- To view a book, pass the book id to the show function:

        magicBloxReader.show(578)

#### Turn to next / previous page

- The Book Reader contains methods to show the next or previous page in your book:

        magicBloxReader.goNext()
        
        magicBloxReader.goPrev()

#### Force screen orientation

- The Book Reader contains method to force a specific screen orientation:

        magicBloxReader.forceOrientation(Configuration.ORIENTATION_LANDSCAPE) // For portrait mode use Configuration.ORIENTATION_PORTRAIT      
        
#### Listen to page display

- You can set up a callback to be called when a page is displayed :

        magicBloxReader.setOnPageChangeListener(object : OnPageChangeListener {
        
                override fun onPageDisplayed(index: Int) {
                    Log.d("MagicBlox Reader", "Showing Page $index")
                }
                
                override fun onBookClosed() {
                    Log.d("MagicBlox Reader", "Book is closed")
                }
        })
        
#### Listen to screen orientation

- You can set up a callback to be called when a screen orientation is changed:

        setOnScreenOrientationChangeListener(object : OnScreenOrientationChangeListener {
            override fun onScreenOrientationChanged(newOrientation: Int) {
                if (newOrientation == Configuration.ORIENTATION_LANDSCAPE)
                    Log.d("MagicBlox Reader", "Current orientation is LANDSCAPE")
                else
                    Log.d("MagicBlox Reader", "Current orientation is PORTRAIT")
            }
        })


              
## Sample project

The `sample` module demonstrates what the library offers. To run it:

1. Clone the repository
2. Open the `android` folder in Android Studio
3. Run the `sample` app
4. Enter a book ID and either your Worker URL or an access token, then press Start



## Building

- JDK 17 or newer
- Gradle 8.14.3 (through the wrapper), Android Gradle Plugin 8.13.2, Kotlin 2.2.21

        ./gradlew :MagicBloxReader:assembleRelease :sample:assembleDebug



## Releasing a new version to Maven Central

One-time setup:

- Create an account on https://central.sonatype.com and verify the namespace that `GROUP` in `gradle.properties` names (`io.github.magicbloxsoftware` is verified through the GitHub organization)
- Generate a user token there (Account -> Generate User Token) and export it as `CENTRAL_USERNAME` and `CENTRAL_PASSWORD`
- Create a GPG key and publish its public half to a key server (`gpg --gen-key`, then `gpg --keyserver keyserver.ubuntu.com --send-keys <KEY_ID>`)

To release, from the repository root:

        android/scripts/release.sh 2.0.0 --dry-run    # builds the bundle, uploads nothing
        android/scripts/release.sh 2.0.0              # builds, signs, uploads, tags android-2.0.0

The upload then waits at https://central.sonatype.com/publishing/deployments until you press Publish. A published version cannot be changed or removed.



## Third-party code

The reader includes a copy of GestureViews (Apache License 2.0). See [`third_party`](third_party/README.md).
