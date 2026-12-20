//
//  Theme.swift
//  MagicBloxSwift
//
//  Created by Brandon on 1/11/21.
//


import Foundation
import UIKit


struct Theme {
	
	static let cellSpacing:CGFloat = 10
	
	enum Colors {
		case gray
		case buttonOverlay
		
		var color: UIColor {
			switch self {
			case .gray:
				return  UIColor(red: 0.40, green: 0.40, blue: 0.40, alpha: 1.00)
			case .buttonOverlay:
				return UIColor(red: 0.37, green: 0.37, blue: 0.37, alpha: 0.7)
			}
		}
	}
	
}


