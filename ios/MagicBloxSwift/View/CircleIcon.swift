//
//  CircleIcon.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/10/20.
//

import Foundation
import UIKit
import TinyConstraints


class CircleIcon: UIButton {
	
	let inset:CGFloat = 10

	/// Where the reader's icons live, whichever way the library was installed.
	private static let iconBundle: Bundle = {
		#if SWIFT_PACKAGE
		// Swift Package Manager: Assets.xcassets is in the package's resource bundle.
		return Bundle.module
		#else
		// CocoaPods: the podspec's resource_bundle puts it in MBIcons.bundle.
		let base = Bundle(for: CircleIcon.self)
		if let url = base.url(forResource: "MBIcons", withExtension: "bundle"),
		   let bundle = Bundle(url: url) {
			return bundle
		}
		// Built as a plain framework: the asset catalog is in the framework itself.
		return base
		#endif
	}()

	convenience init(name: String, size: CGFloat) {
		self.init(type:.custom)
		let image = UIImage(named: name, in: CircleIcon.iconBundle, compatibleWith: nil)!
		setImage(image, for: .normal)
		imageEdgeInsets = UIEdgeInsets(top: inset, left: inset, bottom: inset, right: inset)
		contentMode = .scaleAspectFill
		backgroundColor = Theme.Colors.buttonOverlay.color
		layer.cornerRadius = size/2
		height(size)
		width(size)
	}
	
}
