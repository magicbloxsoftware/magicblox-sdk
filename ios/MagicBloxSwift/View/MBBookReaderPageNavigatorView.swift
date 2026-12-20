//
//  MBBookReaderPageNavigatorView.swift
//  MagicBloxSwift
//
//  Created by Brandon on 1/21/21.
//

import Foundation
import UIKit


enum ScrollDirection {
	case PREV
	case NEXT
}

protocol PageNavigatorDelegate: class {
	func onTurnPage(_ direction: ScrollDirection)
}

public class MBBookReaderPageNavigatorView: UIView  {
	
	weak var delegate: PageNavigatorDelegate?
	
	var currentPage: Int = 0 {
		didSet{
			adjustButtonVisibility()
		}
	}
	
	var pagesCount: Int = 0
	
	private lazy var leftButton: CircleIcon = {
		let b = CircleIcon(name:"left", size: 45)
		b.addTarget(self, action: #selector(onPrevPage(_:)), for: .touchUpInside)
		b.isHidden = true
		return b
	}()
	
	private lazy var rightButton: CircleIcon = {
		let b = CircleIcon(name:"right", size: 45)
		b.addTarget(self, action: #selector(onNextPage(_:)), for: .touchUpInside)
		b.isHidden = true
		return b
	}()
	
	override init(frame: CGRect) {
		super.init(frame: frame)
		addSubviews()
		addViewLayouts()
	}
	
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}
	
	private func addSubviews() {
		for sv in [leftButton, rightButton] {
			addSubview(sv)
		}
	}
	
	private func addViewLayouts() {
		leftButton.left(to: self)
		leftButton.centerY(to: self)
		rightButton.right(to: self)
		rightButton.centerY(to: self)
	}
	
	@objc
	private func onPrevPage(_ sender: UIButton) {
		delegate?.onTurnPage(.PREV)
	}
	
	@objc
	private func onNextPage(_ sender: UIButton) {
		delegate?.onTurnPage(.NEXT)
	}
	
	private func adjustButtonVisibility() {
		if currentPage == 0 {
			self.leftButton.isHidden = true
			self.rightButton.isHidden = false
		} else if currentPage == pagesCount-1 {
			self.leftButton.isHidden = false
			self.rightButton.isHidden = true
		} else {
			self.leftButton.isHidden = false
			self.rightButton.isHidden = false
		}
	}
	
}
