//
//  Extensions.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/10/20.
//

import Foundation
import UIKit


// MARK:- UIWindow
extension UIWindow {
	static var isLandscape: Bool {
		if #available(iOS 13.0, *) {
			return UIApplication.shared.windows
				.first?
				.windowScene?
				.interfaceOrientation
				.isLandscape ?? false
		} else {
			return UIApplication.shared.statusBarOrientation.isLandscape
		}
	}
}


// Arrays
extension Array {
	subscript(optional i: Index) -> Iterator.Element? {
		return self.indices.contains(i) ? self[i] : nil
	}
	
}

