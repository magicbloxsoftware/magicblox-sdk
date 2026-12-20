import Foundation
import UIKit
import MagicBloxSwift

/// Swift half of the React Native module: opens the native reader and reports
/// its events. `RCTMagicBloxReader.mm` is the Objective-C++ half that React
/// Native talks to.
@objc(MagicBloxReaderBridge)
public class MagicBloxReaderBridge: NSObject, MBBookReaderDelegate {

    @objc public var pageDisplayedHandler: ((Int) -> Void)?
    @objc public var bookClosedHandler: (() -> Void)?

    private weak var reader: MBBookReaderViewController?

    @objc(openBook:options:)
    public func open(bookId: Int, options: [String: Any]) {
        let accessToken = options["accessToken"] as? String
        let workerURL = (options["workerUrl"] as? String).flatMap { URL(string: $0) }
        let workerToken = options["workerToken"] as? String
        let tokenRequestHeaders = options["tokenRequestHeaders"] as? [String: String] ?? [:]
        let devMode = options["devMode"] as? Bool ?? false
        let startOnLastPage = options["startOnLastPage"] as? Bool ?? false
        let option: BookReaderOptions? = startOnLastPage ? .startOnLastPage : nil

        DispatchQueue.main.async {
            let reader: MBBookReaderViewController
            if let workerURL = workerURL {
                reader = MBBookReaderViewController(
                    nid: bookId,
                    workerURL: workerURL,
                    workerToken: workerToken,
                    tokenRequestHeaders: tokenRequestHeaders,
                    option: option
                )
            } else if let accessToken = accessToken, !accessToken.isEmpty {
                reader = MBBookReaderViewController(nid: bookId, accessToken: accessToken, option: option)
            } else {
                return
            }
            reader.devMode = devMode
            reader.delegate = self
            reader.modalPresentationStyle = .fullScreen

            guard let presenter = MagicBloxReaderBridge.topViewController() else { return }
            self.reader = reader
            presenter.present(reader, animated: true)
        }
    }

    @objc public func goToNextPage() {
        DispatchQueue.main.async {
            self.reader?.goToNextPage()
        }
    }

    @objc public func goToPreviousPage() {
        DispatchQueue.main.async {
            self.reader?.goToPreviousPage()
        }
    }

    // MARK: - MBBookReaderDelegate

    public func onPageDisplayed(_ page: Int) {
        pageDisplayedHandler?(page)
    }

    public func onBookClosed() {
        bookClosedHandler?()
    }

    public func onOrientationChange(_ orientation: Orientation) {}

    // MARK: - Helpers

    private static func topViewController() -> UIViewController? {
        let keyWindow = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        var top = keyWindow?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
