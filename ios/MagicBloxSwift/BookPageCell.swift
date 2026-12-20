//
//  BookPageCell.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/10/20.
//

import Foundation
import UIKit
import SDWebImage

internal class BookPageCell: UICollectionViewCell {
	
	static let reuseId = "BookPageCellId"
	
	private lazy var imageView: UIImageView = {
		let v = UIImageView(frame: CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height))
		v.contentMode = .scaleAspectFit
		v.sd_imageIndicator = SDWebImageActivityIndicator.white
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
		sv.isMultipleTouchEnabled = true
		sv.contentInsetAdjustmentBehavior = .never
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
		imageView.image = nil
		resetScroll()
	}
	
	

	
	func setImage(_ urlString: String) {
		imageView.sd_setImage(with: URL(string: urlString)) { (_,_,_,_)  in
//			self.resetScroll()
		}
		
		imageView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
		scrollView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
		
		self.scrollView.contentSize = CGSize(width: scrollView.frame.size.width, height:self.scrollView.frame.size.height);
		self.scrollView.contentOffset = CGPoint(x: 0, y: 0)
	}
	
	private func resetScroll(){
		self.scrollView.setZoomScale(1, animated: false)
	}
	
	private func setupViews() {
		addSubview(scrollView)
		scrollView.addSubview(imageView)
		scrollView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
	}
	
	private func setupGestures() {
		let doubleTapZoom = UITapGestureRecognizer(target: self, action: #selector(doubleTapToZoom(recognizer:)))
		doubleTapZoom.numberOfTapsRequired = 2
		self.scrollView.addGestureRecognizer(doubleTapZoom)
	}
	
	private func zoomRectForScale(scale : CGFloat, center : CGPoint) -> CGRect {
		var zoomRect = CGRect.zero
		zoomRect.size.height = self.imageView.frame.size.height / scale;
		zoomRect.size.width  = self.imageView.frame.size.width  / scale;
		let newCenter = self.imageView.convert(center, from: self)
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
	
}

// MARK: - Scroll View Delegate
extension BookPageCell: UIScrollViewDelegate {
	
	func viewForZooming(in scrollView: UIScrollView) -> UIView? {
		return self.imageView
	}
	
}
