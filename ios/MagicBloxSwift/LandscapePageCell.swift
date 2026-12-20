//
//  LandscapePageCell.swift
//  MagicBloxSwift
//
//  Created by Brandon on 2/13/21.
//


import Foundation
import UIKit
import SDWebImage


enum ImageAlign {
	case left
	case right
}

class PageAlignView: UIView  {
	
	private lazy var imageView: UIImageView = {
		let v = UIImageView(frame: .zero)
		v.contentMode = .scaleAspectFit
		v.sd_imageIndicator = SDWebImageActivityIndicator.white
		return v
	}()
	
	private var side: ImageAlign!
	
	convenience init(side: ImageAlign) {
		self.init(frame: .zero)
		self.side = side
		addSubviews()
	}
	
	
	override func layoutSubviews() {
		super.layoutSubviews()
	}
	private func addSubviews() {
		addSubview(imageView)
	}
	
	
	func setImage(_ urlString: String) {
				imageView.sd_setImage(with: URL(string:urlString)) {[self] (image, error, _, _) in
					guard let image = image else { return }
					let width = image.size.width
					let height = image.size.height
					if ( width >  image.size.height) {
						let percentage = UIScreen.main.bounds.width / width;
						let possibleHeight = percentage * height
						imageView.height( round(possibleHeight))
						imageView.width(min: nil, max: UIScreen.main.bounds.width, priority: .defaultHigh)
					} else {
						let percentage = UIScreen.main.bounds.height / height;
						let newWidth = percentage * width;
						imageView.width( round(newWidth))
						imageView.height(min: nil, max: UIScreen.main.bounds.height, priority: .defaultHigh)
					}
		
					switch side {
					case .left:
						self.imageView.left(to: self)
						break
					case .right:
						self.imageView.right(to: self)
						break
					default:
						return
					}
					imageView.layoutIfNeeded()
				}
		
			}
		
		
}


internal class LandscapePageCell: UICollectionViewCell {
	
	static let reuseId = "LandscapePageCell"
	
	private lazy var leftPage: PageAlignView = {
		let v = PageAlignView(side: .right)
		return v
	}()
	
	private lazy var rightPage: PageAlignView = {
		let v =  PageAlignView(side: .left)
		return v
	}()
	
	private lazy var mainView: UIView = {
		let v = UIView()
		return v
	}()
	
	lazy var scrollView: UIScrollView = {
		let sv = UIScrollView()
		sv.maximumZoomScale = 4.0
		sv.delegate = self
		sv.zoomScale = 1.0
		sv.minimumZoomScale = 1.0
		sv.showsVerticalScrollIndicator = false
		sv.showsHorizontalScrollIndicator = false
		sv.autoresizingMask = .flexibleWidth
		sv.contentInsetAdjustmentBehavior = .never

		sv.isMultipleTouchEnabled = true
		return sv
	}()
	
	override init(frame: CGRect) {
		super.init(frame: frame)
		setupViews()
		setupGestures()
	}
	
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	override func prepareForReuse() {
		super.prepareForReuse()
		resetScroll()
	}

	override func layoutSubviews() {
		super.layoutSubviews()
//		mainView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
//		setImageLayout()

	}
	
	func configureDataSource(_ data: MBLandscapePage) {
		
		var pages = [data.left]
		
		if let right = data.right {
			pages.append(right)
		}
		
		leftPage.setImage(pages[0]!.pages)
		rightPage.setImage(pages[1]!.pages)
		mainView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
		setImageLayout()
		resetScroll()
	}
	
	private func resetScroll(){
		self.scrollView.setZoomScale(1, animated: false)
	}
	
	private func setupViews() {
		addSubview(scrollView)
		scrollView.edges(to: self)
		setImageLayout()
		mainView.addSubview(leftPage)
		mainView.addSubview(rightPage)
		scrollView.addSubview(mainView)
		mainView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
	}
	
	private func setImageLayout() {
		leftPage.frame = CGRect(x: 0, y: 0, width: bounds.width/2, height: bounds.height)
		rightPage.frame = CGRect(x: leftPage.bounds.width, y: 0, width: bounds.width/2, height: bounds.height)
	}
	
	private func setupGestures() {
		let doubleTapZoom = UITapGestureRecognizer(target: self, action: #selector(doubleTapToZoom(recognizer:)))
		doubleTapZoom.numberOfTapsRequired = 2
		self.scrollView.addGestureRecognizer(doubleTapZoom)
	}
	
	private func zoomRectForScale(scale : CGFloat, center : CGPoint) -> CGRect {
		var zoomRect = CGRect.zero
		zoomRect.size.height = self.mainView.frame.size.height / scale;
		zoomRect.size.width  = self.mainView.frame.size.width  / scale;
		let newCenter = self.mainView.convert(center, from: self)
		zoomRect.origin.x = newCenter.x - ((zoomRect.size.width / 2.0));
		zoomRect.origin.y = newCenter.y - ((zoomRect.size.height / 2.0));
		return zoomRect;
	}
	
	
	@objc
	private func doubleTapToZoom(recognizer:  UITapGestureRecognizer) {
		// If already zoomed in
		if self.scrollView.zoomScale > scrollView.minimumZoomScale {
			scrollView.setZoomScale(scrollView.minimumZoomScale, animated: true)
		}
		else { // Zoom to max
			let zoomRect = zoomRectForScale(scale: scrollView.maximumZoomScale, center: recognizer.location(in: recognizer.view))
			self.scrollView.zoom(to: zoomRect, animated: true)
		}
	}
	
	@objc
	private func orientationChanged() {
		mainView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
	}
	
	
}

// MARK: - Scroll View Delegate
extension LandscapePageCell: UIScrollViewDelegate {
	
	func viewForZooming(in scrollView: UIScrollView) -> UIView? {
		return self.mainView
	}
	
	
	
}
