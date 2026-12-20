//
//  UICollectionView+Extension.swift
//  MagicBloxSwift
//
//  Created by Brandon on 1/21/21.
//

import Foundation


extension UICollectionView {
	
	func scrollToNextItem() {
		let contentOffset = CGFloat(floor(self.contentOffset.x + self.bounds.size.width))
		self.moveToFrame(contentOffset: contentOffset)
	}
	
	func scrollToPreviousItem() {
		let contentOffset = CGFloat(floor(self.contentOffset.x - self.bounds.size.width))
		
		self.moveToFrame(contentOffset: contentOffset)
	}
	
	func moveToFrame(contentOffset : CGFloat, animated: Bool = true) {
		self.setContentOffset(CGPoint(x: contentOffset, y: self.contentOffset.y), animated: animated)
	}
	
	
}


extension Collection where Indices.Iterator.Element == Index {
	 public subscript(safe index: Index) -> Iterator.Element? {
		 return (startIndex <= index && index < endIndex) ? self[index] : nil
	 }
}
