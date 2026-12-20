//
//  BookSwiperViewModel.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/10/20.
//

import Foundation
import UIKit
import SDWebImage

protocol BookSwiperViewModelDelegate: class {
	func resetCellZoom(at index: Int)
}

class BookSwiperViewModel: NSObject {
	
	private var pages: [MBPage] = []
	
	
	private var landscapePages: [MBLandscapePage] = []
	
	
	var nid: Int
	
	var accessToken: String!
	
	/// Set when the reader goes through a MagicBlox Worker (see `/worker`) instead
	/// of calling the MagicBlox API itself. `accessToken` is then a session token
	/// issued by that Worker.
	var workerURL: URL?
	
	var tokenRequestHeaders: [String: String] = [:]
	
	var currentPage: Int = 0
	
	var lastPortraitPage: Int?
	
	var book: MBBook? {
		didSet{
			if let book = book {
				self.currentPage = 0
				self.pages = book.pages.map({ (page) in
					return page
				})
				
				// create landscape pages
				var copyPages = self.pages
				var landscapePages: [MBLandscapePage] = []
				let cover = copyPages.removeFirst()
				landscapePages.append(MBLandscapePage(left: cover, right: nil))
				for index in stride(from: 0, to: copyPages.count, by: 2){
					landscapePages.append(MBLandscapePage(left: copyPages[safe: index], right: copyPages[safe: index+1]))
				}
				self.landscapePages = landscapePages
			}
		}
	}
	
	var delegate: BookSwiperViewModelDelegate?
	
	var orientation: Orientation!
	
	convenience init(nid: Int, workerURL: URL, workerToken: String?, tokenRequestHeaders: [String: String]) {
		self.init(nid: nid, accessToken: "")
		self.accessToken = workerToken
		self.workerURL = workerURL
		self.tokenRequestHeaders = tokenRequestHeaders
	}
	
	/// The Worker's address without a trailing slash, or nil when no Worker is used.
	private var workerBaseURL: String? {
		guard let workerURL = workerURL else { return nil }
		var base = workerURL.absoluteString
		while base.hasSuffix("/") {
			base.removeLast()
		}
		return base
	}
	
	/// Hands back the token for API calls: the one passed in, or a session token
	/// fetched from the Worker's `/token` route.
	func resolveAccessToken(_ callback: @escaping (String?) -> ()) {
		if let accessToken = accessToken {
			callback(accessToken)
			return
		}
		guard let workerBaseURL = workerBaseURL, let tokenURL = URL(string: workerBaseURL + "/token") else {
			callback(nil)
			return
		}
		API.shared.getAccessToken(from: tokenURL, headers: tokenRequestHeaders) { (result) in
			switch result {
			case .success(let token):
				self.accessToken = token
				callback(token)
			case .failure(_):
				callback(nil)
			}
		}
	}
	
	/// Loads the book, through the Worker when one is set. Calls back with nil
	/// when it could not be loaded.
	func fetchBook(_ callback: @escaping (MBBook?) -> ()) {
		fetchBook(mayReauthenticate: true, callback)
	}
	
	private func fetchBook(mayReauthenticate: Bool, _ callback: @escaping (MBBook?) -> ()) {
		resolveAccessToken { (accessToken) in
			guard let accessToken = accessToken else {
				callback(nil)
				return
			}
			API.shared.getBookByNid(self.nid, token: accessToken, baseURL: self.workerBaseURL) { (result) in
				switch result {
				case .success(let book):
					callback(book)
				case .failure(let error):
					// A Worker session token lasts 30 minutes. When the Worker rejects
					// ours, get a new one from /token and try once more.
					if case .Unauthorized = error, mayReauthenticate, self.workerURL != nil {
						self.accessToken = nil
						self.fetchBook(mayReauthenticate: false, callback)
					} else {
						callback(nil)
					}
				}
			}
		}
	}
	
	init(nid: Int, accessToken: String) {
		self.nid = nid
		self.accessToken = accessToken
		
		if UIScreen.main.bounds.width > UIScreen.main.bounds.height{
			self.orientation = .landscape
		} else {
			self.orientation = .portrait
		}
		
	}
	
	private func prefetchImagesFromIndex(_ index: Int) {
		var prefetchUrls:[String] = []
		if let image1 = pages[optional:index+1] {
			prefetchUrls.append(image1.pages)
		}
		if let image2 = pages[optional:index+2] {
			prefetchUrls.append(image2.pages)
		}
		if let image3 = pages[optional:index+2] {
			prefetchUrls.append(image3.pages)
		}
		if prefetchUrls.count > 0 {
			let urls = prefetchUrls.map { (url) in return URL(string: url)! }
			SDWebImagePrefetcher.shared.prefetchURLs(urls)
		}
	}
	
	private func prefetchImagesFromIndexLandscape(_ index: Int) {
		var prefetchUrls:[String] = []
		if let page1 = landscapePages[optional:index+1] {
			if let left = page1.left {
				prefetchUrls.append(left.pages)
			}
			if let right = page1.right {
				prefetchUrls.append(right.pages)
			}
		}
		if let page2 = landscapePages[optional:index+2] {
			if let left = page2.left {
				prefetchUrls.append(left.pages)
			}
			if let right = page2.right {
				prefetchUrls.append(right.pages)
			}
		}
	
		if prefetchUrls.count > 0 {
			let urls = prefetchUrls.map { (url) in return URL(string: url)! }
			SDWebImagePrefetcher.shared.prefetchURLs(urls)
		}
	}
	
	public func getPagesCount() -> Int {
		switch orientation {
		case .landscape:
			return landscapePages.count
		case .portrait:
			return pages.count
		case .none:
			return 0
		}
	}
	
	
	
}

// MARK: - Book Datasource
extension BookSwiperViewModel: UICollectionViewDataSource {
	
	public func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
		if self.orientation == Orientation.landscape {
			return landscapePages.count > 0 ? landscapePages.count : 0
		}
		return pages.count > 0 ? pages.count : 0
	}
	
	
	
	public func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
		
		if self.orientation == Orientation.landscape {
			
			let landscapePage = self.landscapePages[indexPath.row]
			
			prefetchImagesFromIndexLandscape(indexPath.row)
			
			if landscapePage.right != nil {
				let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LandscapePageCell.reuseId, for: indexPath) as! LandscapePageCell
				cell.configureDataSource(landscapePage)
				return cell
			} else {
				let cell = collectionView.dequeueReusableCell(withReuseIdentifier: BookPageCell.reuseId, for: indexPath) as! BookPageCell
				cell.setImage(landscapePage.left!.pages)
				return cell
			}
		}
		
		let cell = collectionView.dequeueReusableCell(withReuseIdentifier: BookPageCell.reuseId, for: indexPath) as! BookPageCell
		let page = pages[indexPath.row]
		cell.setImage(page.pages)
		prefetchImagesFromIndex(indexPath.row)
		return cell
	}
	
	public func numberOfSections(in collectionView: UICollectionView) -> Int {
		return 1
	}
	
	
}
