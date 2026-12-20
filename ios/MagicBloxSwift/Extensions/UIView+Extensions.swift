//
//  UIView+Extensions.swift
//  MagicBloxSwift
//
//  Created by Brandon on 3/4/21.
//

import Foundation


extension UIView {
	
	func fadeOut() {
		UIView.animate(withDuration: 1.0, delay: 0, options: .allowUserInteraction, animations: {
			// Xcode treats the view as hidden if animation is to 0. So this is a little hack.
			// https://stackoverflow.com/questions/25477093/difficulty-allowing-user-interaction-during-uiview-animation
			self.alpha =  0.010000001
		})
	}
	
}
