# MagicBloxSwift

The MagicBlox reader for iOS. This library is designed to work with the MagicBlox [API](https://api.magicblox.com/v1/docs/).

## Features

#### Book Reader

- View and swipe through books through the `MBBookReaderViewController`
- Pinch / Double tap to zoom in on pages within the Book Reader
- Supports portrait and landscape orientation
- Delegate methods to detect book readers events

## Requirements

- iOS 15.0+
- Xcode 13+
- Swift 5+
- A MagicBlox Worker, or an access token. See [Connecting to MagicBlox](#connecting-to-magicblox).

## Installation

#### Swift Package Manager (recommended)

In Xcode choose **File > Add Package Dependencies...** and paste:

```
https://github.com/magicbloxsoftware/magicblox-sdk
```

Or, in a `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/magicbloxsoftware/magicblox-sdk", from: "1.40.0")
]
```

Then `import MagicBloxSwift`.

#### CocoaPods

Add to your `Podfile`:

```ruby
pod 'MagicBloxSwift', :git => 'https://github.com/magicbloxsoftware/magicblox-sdk.git', :tag => '1.40.0'
```

Then run `pod install`.

If your `Podfile` does not have `use_frameworks!`, also add
`pod 'SDWebImage', :modular_headers => true`. The reader is written in Swift and
uses SDWebImage, which CocoaPods only makes importable from Swift that way.

## Connecting to MagicBlox

There are two ways for the reader to load a book.

#### Through your Worker (recommended)

Deploy the [`worker`](../worker) from this repository and give the reader its
address. The reader gets a 30-minute session token from the Worker's `/token`
route, loads the book from its `/book` route, and asks for a new session token
when the old one is rejected. No MagicBlox credential or MagicBlox token is in
the app.

```swift
let vc = MBBookReaderViewController(
    nid: 1234,
    workerURL: URL(string: "https://<your-worker>.workers.dev")!,
    // Sent with the reader's /token requests; whatever your Worker checks:
    tokenRequestHeaders: ["Authorization": "Bearer \(userSignIn)"]
)
navigationController?.show(vc, sender: nil)
```

If your app already has a session token from the Worker, pass it as
`workerToken:` and the reader uses it instead of fetching its own.

`devMode` has no effect here: the Worker decides which MagicBlox API it uses.

#### With an access token

If you have a token from MagicBlox's
[`/authentication`](https://api.magicblox.com/v1/docs/#/authentication) endpoint,
pass it in directly, as shown under Usage. The reader then calls the MagicBlox
API itself. Get that token on a server; do not call `/authentication` from the
app, because that would put your `secretKey` inside the app, where it can be
read out of the binary.

## Usage

### Magicblox Book Reader

You can initialize the `MBBookReaderViewController` by passing in book `nid` and `accessToken`.

```swift

let vc =  MBBookReaderViewController(nid: 1234, accessToken: "example-access-token")

```

#### View Book

To view a book, you can simply present the controller on your navigation stack.

```swift

func  openBook() {



let vc =  MBBookReaderViewController(nid: 1234, accessToken: "example-access-token")

navigationController?.show(vc, sender: nil)



}

```

The reader can also be presented instead of pushed
(`present(vc, animated: true)`); its close button then dismisses it.

#### Turn to next / previous page

The Book Reader contains methods to show the next or previous page in your book.

```swift

let bookReaderVC =  MBBookReaderViewController(nid: 1234, accessToken: "example-access-token")



func  openBook() {

navigationController?.show(bookReaderVC, sender: nil)

}



// other code

...



// Turn pages



func  turnToNextPage() {

bookReaderVC.goToNextPage()

}



func  turnToPreviousPage() {

bookReaderVC.goToPreviousPage()

}




```

#### Enable dev mode

To make request to the dev environment, just set the `devMode` variable to `true` in the Book Reader. Please make sure you provide the correct `accessToken` for the environment This only applies when you pass an `accessToken`; with a Worker, point the reader at your dev Worker instead (`npm run deploy:dev` in `worker`).

```swift

func  openBook() {



let vc =  MBBookReaderViewController(nid: 1234, accessToken: "dev-access-token")

vc.delegate  =  self

vc.devMode  =  true

navigationController?.show(vc, sender: nil)



}

```

### Book Reader Delegate

By conforming to the `MBBookReaderDelegate` protocol you can receive events coming from the book reader.

```swift

func  openBook() {



let vc =  MBBookReaderViewController(nid: 1234, accessToken: "example-access-token")

vc.delegate  =  self

navigationController?.show(vc, sender: nil)



}



// MARK:- Book Reader Delegate

extension ViewController: MBBookReaderDelegate {



func  onPageDisplayed(_  page: CGFloat) {

print("displayed page: \(page)")

}



func  onBookClosed() {

print("Runs when book closes")

}



}

```

## Special Use Cases

Lock orientation: Parent view orientation locked [see example](https://www.zerotoappstore.com/how-to-force-landscape-orientation-swift.html)

## Example project

The `Example` folder has a project demonstrating what the library offers. To run it:

1. Clone the repository.

2. `cd ios/Example` and run `pod install`.

3. Open the `.xcworkspace` file.

4. In `ViewController.swift`, set `bookNid` to the book you wish to view.

5. Set either `workerURL` (your Worker's address) or `token` (an access token).

6. Run the project!

## Releasing

From the repository root:

```sh
ios/scripts/release.sh 1.40.0 --dry-run   # shows the steps
ios/scripts/release.sh 1.40.0             # bumps the podspec, tags, pushes
```

`Package.swift` and `MagicBloxSwift.podspec` live at the repository root because
Swift Package Manager and CocoaPods only look there.
