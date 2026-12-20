//
//  MBModels.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/8/20.
//

import Foundation

public struct AccessToken: Codable {
	public let accessToken: String
	
	enum CodingKeys: String, CodingKey {
		case accessToken
	}
}


struct MBBook: Codable {
	
	let authors, categories,features,keywords:[String]
	let coverImage,description,title:String
	let nid:Int
	let pages: [MBPage]
	
	enum CodingKeys: String, CodingKey {
		case authors
		case categories
		case features
		case keywords
		case coverImage
		case description
		case title
		case nid
		case pages
	}
}


struct MBPage: Codable {
	let pages: String
	
	enum CodingKeys: String, CodingKey {
		case pages
	}
}


struct MBLandscapePage {

	var left: MBPage?
	var right: MBPage?
	
}
