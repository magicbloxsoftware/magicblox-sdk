//
//  MBBookReader.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/7/20.
//

import Foundation
import UIKit
import TinyConstraints


public enum BookReaderOptions {
	case startOnLastPage
	
}

public protocol MBBookReaderDelegate {
	func onPageDisplayed(_ page: Int)
	func onBookClosed()
	func onOrientationChange(_ orientation: Orientation)
}


public class MBBookReaderViewController: UIViewController {
	
	
	private lazy var closeButton: CircleIcon = {
		let b = CircleIcon(name:"close", size: 45)
		b.addTarget(self, action: #selector(closeVC(_:)), for: .touchUpInside)
		return b
	}()
	
	private lazy var pageNavigator: MBBookReaderPageNavigatorView = {
		let b = MBBookReaderPageNavigatorView()
		b.delegate = self
		return b
	}()
	
	
	private lazy var loadingView: LoadingView = {
		let v = LoadingView(frame: .zero)
		return v
	}()
	
	private lazy var bookSwiperView: UICollectionView = {
		let l = UICollectionViewFlowLayout()
		l.scrollDirection = .horizontal
		let cv = UICollectionView(frame: getFrameForLayout(), collectionViewLayout: l)
		cv.register(BookPageCell.self, forCellWithReuseIdentifier: BookPageCell.reuseId)
		cv.register(LandscapePageCell.self, forCellWithReuseIdentifier: LandscapePageCell.reuseId)
		cv.delegate = self
		cv.contentInsetAdjustmentBehavior = .never
		cv.showsHorizontalScrollIndicator = false
		cv.isPagingEnabled = true
		cv.isHidden = true
		cv.dataSource = viewModel
		cv.backgroundColor = Theme.Colors.gray.color
		return cv
	}()
	
	public var delegate: MBBookReaderDelegate?
	
	private var isScrolling: Bool = false
	
	private var isLoading: Bool = false
	
	private var option: BookReaderOptions?
	
	private var viewModel: BookSwiperViewModel!
	
	private var interfaceTimer: Timer?
	
	
	public var devMode: Bool = false {
		didSet {
			API.shared.setDev(devMode)
		}
	}
	
	public override var shouldAutorotate: Bool{
		return true
	}
	
	public init(nid: Int, accessToken: String, option: BookReaderOptions? = nil ) {
		super.init(nibName: nil, bundle: nil)
		self.option = option
		viewModel = BookSwiperViewModel(nid: nid, accessToken: accessToken)
		viewModel.delegate = self
	}
	
	/// Opens a book through your MagicBlox Worker (see `/worker`). The app holds no
	/// MagicBlox credentials or MagicBlox token: the reader gets a 30-minute session
	/// token from the Worker's `/token` route and loads the book from its `/book`
	/// route. When the Worker rejects the session token, the reader asks for a new
	/// one and tries again.
	///
	/// - Parameters:
	///   - workerURL: Address of your Worker, e.g. `https://<name>.workers.dev`.
	///   - workerToken: A session token your app already got from the Worker's
	///     `/token` route. Leave it out and the reader gets one itself.
	///   - tokenRequestHeaders: Sent with the reader's `/token` requests, e.g. your
	///     user's session in `Authorization`, so the Worker can decide who gets a token.
	public init(nid: Int, workerURL: URL, workerToken: String? = nil, tokenRequestHeaders: [String: String] = [:], option: BookReaderOptions? = nil ) {
		super.init(nibName: nil, bundle: nil)
		self.option = option
		viewModel = BookSwiperViewModel(nid: nid, workerURL: workerURL, workerToken: workerToken, tokenRequestHeaders: tokenRequestHeaders)
		viewModel.delegate = self
	}
	
	public override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)
		isLoading = true
		
		let tap = UITapGestureRecognizer(target: self, action: #selector(self.handleTap(_:)))
		tap.numberOfTapsRequired = 1
		self.bookSwiperView.addGestureRecognizer(tap)
		
		viewModel.fetchBook { (book) in
			guard let book = book else {
				DispatchQueue.main.async {
					self.isLoading = false
					self.loadingView.stopAnimating()
					self.showAlert()
				}
				return
			}
			self.viewModel.book = book
			// No way to alert when first page is displayed so we have to do it on load.
			DispatchQueue.main.async {
				self.loadingView.stopAnimating()
				self.bookSwiperView.isHidden = false
				if book.pages.count > 0 {
					self.pageNavigator.pagesCount = self.viewModel.getPagesCount()
					self.updatePage(0)
				}
				self.isLoading = false
				self.bookSwiperView.reloadData()
				self.fadeButtons()
			
				if let option = self.option {
					self.setOption(option)
				}
			}
		}
	}
	
	public override func viewDidDisappear(_ animated: Bool) {
		super.viewDidDisappear(animated)
		delegate?.onBookClosed()
	}
	
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}
	
	public override func viewDidLoad() {
		super.viewDidLoad()
		self.navigationController?.setNavigationBarHidden(true, animated: false)
		NotificationCenter.default.addObserver(self, selector: #selector(rotated), name: UIDevice.orientationDidChangeNotification, object: nil)
	}
	
	public override func viewWillLayoutSubviews() {
		super.viewWillLayoutSubviews()
		bookSwiperView.frame = getFrameForLayout()
		if !isLoading && viewModel.book != nil {
			DispatchQueue.main.async {
				self.bookSwiperView.reloadData()
			}
		}
	}
	
	public override func loadView() {
		super.loadView()
		view.backgroundColor = Theme.Colors.gray.color
		addSubviews()
		addViewLayouts()
	}
	
	// MARK:- Log orientation change
	public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
		if isLoading {
			return
		}
		
		DispatchQueue.main.async {
			self.loadingView.startAnimating()
		}
		
		coordinator.animate(alongsideTransition: nil) { [self] _ in
			
			if UIScreen.main.bounds.width > UIScreen.main.bounds.height{
				self.viewModel.orientation = Orientation.landscape
				self.delegate?.onOrientationChange(.landscape)
			} else {
				self.viewModel.orientation = Orientation.portrait
				self.delegate?.onOrientationChange(.portrait)
			}
			if !isLoading && viewModel.book != nil {
				
				
				
				if viewModel.currentPage > 0 {
					
					// landscape to portrait
					if viewModel.orientation == Orientation.portrait {
						
						
						let portraitLeftPage = viewModel.lastPortraitPage ?? (viewModel.currentPage * 2)-1
						viewModel.currentPage = portraitLeftPage
						
					} else {
						// Portrait to landscape
						var currentPage = viewModel.currentPage
						
						if currentPage % 2 != 0 { // odd page
							var page = Double(currentPage) / 2
							page.round(.up)
							let rounded = Int(page)
							currentPage = rounded
						} else {
							currentPage = currentPage/2
						}
						viewModel.currentPage = currentPage
					}
				}
				
				
				DispatchQueue.main.async {
					self.bookSwiperView.reloadData()
					let indexPath = IndexPath(item: self.viewModel.currentPage, section: 0)
					self.bookSwiperView.layoutIfNeeded()
					self.bookSwiperView.isPagingEnabled = false
					self.bookSwiperView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
					self.bookSwiperView.isPagingEnabled = true
					self.loadingView.stopAnimating()
				}
				
				
			}
		}
	}
	
	// MARK:- Set correct page when orientation switches
	public override func willTransition(to newCollection: UITraitCollection, with coordinator: UIViewControllerTransitionCoordinator) {
		bookSwiperView.collectionViewLayout.invalidateLayout() // redraw collectionview for height
		
		if UIApplication.shared.applicationState != .background {
			handleRotateOrientation()
		}
		
	}
	// MARK:- Public Methods
	
	public func goToNextPage() {
		self.onTurnPage(.NEXT)
	}
	
	public func goToPreviousPage() {
		self.onTurnPage(.PREV)
	}
	
	
	// MARK:- Private Methods
	
	private func addSubviews() {
		for sv in [bookSwiperView, closeButton,loadingView, pageNavigator] {
			view.addSubview(sv)
		}
	}
	
	private func addViewLayouts() {
		closeButton.top(to: view.layoutMarginsGuide,offset: 10)
		closeButton.right(to: view.layoutMarginsGuide)
		loadingView.center(in: view)
		loadingView.startAnimating()
		pageNavigator.left(to: view.layoutMarginsGuide)
		pageNavigator.right(to: view.layoutMarginsGuide)
		pageNavigator.bottom(to: view.layoutMarginsGuide, offset: -15)
		pageNavigator.height(50)
		loadingView.edges(to: self.view)
		view.bringSubviewToFront(closeButton)
		view.bringSubviewToFront(pageNavigator)
	}
	
	@objc
	private func closeVC(_ sender: UIButton) {
		self.leaveReader()
		self.showButtons()
	}
	
	/// Closes the reader: pops it when it was pushed onto a navigation stack,
	/// dismisses it when it was presented (SwiftUI, React Native, `present(_:)`).
	private func leaveReader() {
		if let navigationController = self.navigationController, navigationController.viewControllers.first !== self {
			navigationController.popViewController(animated: true)
		} else {
			self.dismiss(animated: true)
		}
	}
	
	private func showAlert() {
		let alert = UIAlertController(title: "Error retrieving book", message: "Go back and try again", preferredStyle: .alert)
		alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { (alert) in
			self.leaveReader()
		}))
		self.present(alert, animated: true)
	}
	
	
	private func getFrameForLayout() -> CGRect {
		let x = -Theme.cellSpacing/2
		let width = UIScreen.main.bounds.width+Theme.cellSpacing
		return  CGRect(x: x, y: 0, width: width, height: UIScreen.main.bounds.height)
	}
	
	private func updatePage(_ page: Int, refresh: Bool = true) {
		resetCellZoom(at: viewModel.currentPage)
		viewModel.currentPage = page
		delegate?.onPageDisplayed(page)
		pageNavigator.currentPage = page
		if viewModel.orientation == Orientation.landscape {
			viewModel.lastPortraitPage = nil
		} else {
			viewModel.lastPortraitPage = page
		}
	}
	
	private func setOption(_ option: BookReaderOptions) {
		guard viewModel.book != nil else { return }
		switch option {
		case .startOnLastPage:
			self.updatePage(viewModel.getPagesCount()-1)
			let contentOffset = CGFloat(floor(self.bookSwiperView.contentOffset.x + CGFloat(viewModel.getPagesCount()-1)*self.bookSwiperView.bounds.size.width))
			self.bookSwiperView.moveToFrame(contentOffset: contentOffset, animated: false)
			break
		}
	}
	
	
	@objc
	private func rotated() {
		if UIScreen.main.bounds.width > UIScreen.main.bounds.height{
			viewModel.orientation = .landscape
		} else {
			viewModel.orientation = .portrait
		}
	}
	
	@objc
	func handleTap(_ sender: UITapGestureRecognizer) {
		DispatchQueue.main.async {
			self.showButtons()
		}
	}
	
	
	private func handleRotateOrientation() {
		guard viewModel.book != nil else { return }
		
		DispatchQueue.main.async {
			self.pageNavigator.pagesCount = self.viewModel.getPagesCount()
			self.bookSwiperView.reloadData()
			let indexPath = IndexPath(item: self.viewModel.currentPage, section: 0)
			self.bookSwiperView.layoutIfNeeded()
			
			self.bookSwiperView.isPagingEnabled = false
			self.bookSwiperView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
			self.bookSwiperView.isPagingEnabled = true
		}
	}
	
	// Page Navigator Animations
	private func fadeButtons() {
		if let timer = interfaceTimer {
			timer.invalidate()
		}
		self.interfaceTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { timer in
			self.closeButton.fadeOut()
			self.pageNavigator.fadeOut()
		}
	}
	
	private func showButtons() {
		self.closeButton.alpha = 1
		self.pageNavigator.alpha = 1
		fadeButtons()
	}
	
	deinit {
		NotificationCenter.default.removeObserver(self, name: UIDevice.orientationDidChangeNotification, object: nil)
	}
	
	
}


// MARK:- Collection View Delegate / Flow Delegate
extension MBBookReaderViewController: UICollectionViewDelegateFlowLayout,UICollectionViewDelegate {
	
	public func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumLineSpacingForSectionAt section: Int) -> CGFloat {
		return Theme.cellSpacing
	}
	
	public func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
		return Theme.cellSpacing
	}
	
	public func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
		return CGSize(width: view.bounds.size.width, height: view.bounds.size.height)
	}
	
	public func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAt section: Int) -> UIEdgeInsets {
		let spacing =  Theme.cellSpacing/2
		return UIEdgeInsets(top: 0, left: spacing, bottom: 0, right: spacing)
	}
	
	// Handled when swipping through book
	public func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
		let index = Int(scrollView.contentOffset.x / scrollView.frame.size.width)
		if index != viewModel.currentPage {
			self.updatePage(index)
		}
	}
	
	
	// Handled when programatically scrolling throw book
	public func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
		let index = Int(scrollView.contentOffset.x / scrollView.frame.size.width)
		if index != viewModel.currentPage {
			self.updatePage(index)
		}
		isScrolling = false
	}
	
	
	
}

// MARK: - Page Navigator Delegate
extension MBBookReaderViewController: PageNavigatorDelegate {
	func onTurnPage(_ direction: ScrollDirection) {
		if !isScrolling {
			let index = Int(bookSwiperView.contentOffset.x / bookSwiperView.frame.size.width)
			switch direction {
			case .NEXT:
				if  index != viewModel.getPagesCount()-1 {
					isScrolling = true
					self.bookSwiperView.scrollToNextItem()
				}
				break
			case .PREV:
				if index != 0 {
					isScrolling = true
					self.bookSwiperView.scrollToPreviousItem()
				}
				break
			}
			self.showButtons()
		}
	}
}

// MARK:- Book Swiper View Model Delegate
extension MBBookReaderViewController: BookSwiperViewModelDelegate {
	
	func resetCellZoom(at index: Int) {
		if !isLoading {
			let indexPath = IndexPath(item: index, section: 0)
			DispatchQueue.main.async{
				self.bookSwiperView.reloadItems(at: [indexPath])
			}
		}
	}
	
}


