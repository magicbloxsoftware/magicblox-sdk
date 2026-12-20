//
//  Errors.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/13/20.
//

import Foundation

enum Errors: Error {
	case NotFound
	case Unauthorized
	case NoContent
	case Misformat
	
	var localizedDescription: String {
		switch self {
		case .NotFound:
			return "Nothing found in response"
		case .Unauthorized:
			return "Unauthorized request"
		case .NoContent:
			return "No Content Found"
		case .Misformat:
			return "Data misformat"
		}
		
	}
}
