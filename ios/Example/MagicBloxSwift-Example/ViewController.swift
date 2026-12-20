//
//  ViewController.swift
//  MagicBloxSwift-Example
//
//  Created by Brandon on 12/23/20.
//

import UIKit
import MagicBloxSwift
import TinyConstraints

class ViewController: UIViewController {
		
	private lazy var loadingIndicator: UIActivityIndicatorView = {
		let v = UIActivityIndicatorView(frame: .zero)
		v.hidesWhenStopped = true
		v.color = .white
		return v
	}()

	// Option 1 (recommended): the address of your MagicBlox Worker (see /worker in
	// this repository). The reader gets its session token and the book from it.
	var workerURL: URL? = nil // URL(string: "https://<your-worker>.workers.dev")
	
	// Option 2: an access token from MagicBlox's /authentication endpoint. The
	// reader then calls the MagicBlox API directly.
	var token: String = ""
	
	var bookNid = 3342
	
	var devMode = false
	
	/// The values above can also be passed as launch arguments, which is how
	/// `./run.sh ios` points the example at your local Worker:
	///   -MagicBloxWorkerURL http://localhost:8787 -MagicBloxBookNid 3342
	///   -MagicBloxAccessToken <token> -MagicBloxDevMode YES
	private func readLaunchArguments() {
		let defaults = UserDefaults.standard
		if let value = defaults.string(forKey: "MagicBloxWorkerURL"), let url = URL(string: value) {
			workerURL = url
		}
		if let value = defaults.string(forKey: "MagicBloxAccessToken"), !value.isEmpty {
			token = value
		}
		if defaults.object(forKey: "MagicBloxBookNid") != nil {
			bookNid = defaults.integer(forKey: "MagicBloxBookNid")
		}
		devMode = defaults.bool(forKey: "MagicBloxDevMode")
	}
	
	private var bookReader: MBBookReaderViewController?
	
	// Example Helpers
	private var timer: Timer?
	
	private lazy var showBookButton: UIButton = {
		let b = UIButton(type:.system)
		b.setTitle("Show Book", for: .normal)
		b.addTarget(self, action:#selector(showBookExample), for: .touchUpInside)
		return b
	}()
	
	// MARK: - Turn Page Examples
	private lazy var turnPageHeaderLabel: UILabel = {
		let l = headerGenerator("Turn Pages Example\nRuns every 5 seconds")
		return l
	}()
	
	private lazy var showNextPageExample: UIButton = {
		let b = UIButton(type:.system)
		b.setTitle("Turn Next Page", for: .normal)
		b.addTarget(self, action:#selector(showBookWithNextPageExample), for: .touchUpInside)
		return b
	}()
	
	private lazy var showPrevPageExample: UIButton = {
		let b = UIButton(type:.system)
		b.setTitle("Turn Previous Page", for: .normal)
		b.addTarget(self, action:#selector(showBookWithPrevPageExample), for: .touchUpInside)
		return b
	}()
	
	private lazy var showLockLandscapeExample: UIButton = {
		let b = UIButton(type:.system)
		b.setTitle("Lock landscape orientation", for: .normal)
		b.addTarget(self, action:#selector(showLandscapeLock), for: .touchUpInside)
		return b
	}()
	
	
	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)
		AppUtility.lockOrientation(.all)
	}
	
	
	
	override func loadView() {
		super.loadView()
		let superView = UIView()
		superView.stack([turnPageHeaderLabel, showNextPageExample, showPrevPageExample,showLockLandscapeExample], spacing: 10)
		view.addSubview(showBookButton)
		view.addSubview(superView)
		superView.center(in: view)
		showBookButton.centerX(to: superView)
		showBookButton.bottomToTop(of: superView,offset: -30)
	}
	
	// Actions
	@objc
	private func showBookExample() {
		showBook()
	}
	
	@objc
	private func showBookWithNextPageExample() {
		showBook()
		timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { timer in
			if let bookReader = self.bookReader {
				bookReader.goToNextPage()
			}
		}
	}
	
	@objc
	private func showBookWithPrevPageExample() {
		showBook(with: .startOnLastPage)
		timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { timer in
			if let bookReader = self.bookReader {
				bookReader.goToPreviousPage()
			}
		}
	}
	
	
	@objc
	private func showLandscapeLock() {
		AppUtility.lockOrientation(.landscapeLeft, andRotateTo: .landscapeLeft)
		showBook()
	}
	
	private func showBook(with option: BookReaderOptions? = nil) {
		readLaunchArguments()
		if token.isEmpty, let workerURL = workerURL {
			bookReader = MBBookReaderViewController(nid: bookNid, workerURL: workerURL, option: option)
		} else {
			bookReader = MBBookReaderViewController(nid: bookNid, accessToken: token, option: option)
		}
		bookReader!.devMode = devMode
		bookReader!.delegate = self
		navigationController?.show(bookReader!, sender: nil)
	}
	
	private func headerGenerator(_ text: String) -> UILabel {
		let l = UILabel(frame: .zero)
		l.text = text
		l.font = UIFont.boldSystemFont(ofSize: 16)
		l.textAlignment = .center
		l.numberOfLines = 0
		return l
	}
	
	override var shouldAutorotate: Bool {
		return true
	}
	
	
}

// MARK:- Book Reader Delegate
extension ViewController: MBBookReaderDelegate {
	
	func onOrientationChange(_ orientation: Orientation) {
		print("Reader orientation changed to \(orientation)")
	}
	
	
	func onPageDisplayed(_ page: Int) {
		print("Showing page \(page)")
	}
	
	func onBookClosed() {
		if let timer = timer {
			timer.invalidate()
		}
		bookReader = nil
	}
	
	
	
	
}

