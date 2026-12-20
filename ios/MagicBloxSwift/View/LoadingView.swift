//
//  LoadingView.swift
//  MagicBloxSwift
//
//  Created by Brandon on 3/4/21.
//

import Foundation
import UIKit


public class LoadingView: UIView  {
	
	private lazy var loadingIndicator: UIActivityIndicatorView = {
		let v = UIActivityIndicatorView(frame: .zero)
		v.backgroundColor = Theme.Colors.gray.color
		v.hidesWhenStopped = true
		v.color = .white
		return v
	}()
	
	override public init(frame: CGRect) {
		super.init(frame: frame)
		self.backgroundColor = Theme.Colors.gray.color
		addSubview(loadingIndicator)
		loadingIndicator.center(in: self)
	}
	
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}
	
	public func startAnimating() {
		self.isHidden = false
		loadingIndicator.startAnimating()
	}
	
	
	public func stopAnimating() {
		self.isHidden = true
		loadingIndicator.stopAnimating()
	}
}
