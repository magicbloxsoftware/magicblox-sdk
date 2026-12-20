//
//  API.swift
//  MagicBloxSwift
//
//  Created by Brandon on 12/8/20.
//

import Foundation

class API: NSObject {
	
	private var devMode = false
	
	static let shared = API()
	
	enum Result<Value, Errors> {
		case success(Value)
		case failure(Errors)
	}
	
	func setDev(_ devMode: Bool) {
		self.devMode = devMode
	}
	
	/// Asks a MagicBlox Worker (see `/worker`) for a session token. `url` is the
	/// Worker's `/token` route; it is called with POST and answers `200` with
	/// `{ "accessToken": "..." }`.
	func getAccessToken(from url: URL, headers: [String: String], callback: @escaping (Result<String, Errors>)->()) {
		var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10.0)
		request.httpMethod = HTTPMethod.POST.rawValue
		request.setValue("application/json", forHTTPHeaderField: "Accept")
		for (field, value) in headers {
			request.setValue(value, forHTTPHeaderField: field)
		}
		
		let task = URLSession.shared.dataTask(with: request, completionHandler: { (data, res, error) in
			guard let response = res as? HTTPURLResponse, response.statusCode == 200 else {
				callback(.failure(Errors.Unauthorized))
				return
			}
			guard let token = parseCodable(data: data, codableClass: AccessToken.self) as? AccessToken, !token.accessToken.isEmpty else {
				callback(.failure(Errors.Misformat))
				return
			}
			callback(.success(token.accessToken))
		})
		task.resume()
	}
	
	/// Loads a book. `baseURL` is the address of a MagicBlox Worker when the reader
	/// goes through one; without it the MagicBlox API is called directly.
	func getBookByNid(_ nid: Int, token: String, baseURL: String? = nil, callback: @escaping (Result<MBBook, Errors>)->()) {
		performAsyncRequest(with: getURL(for: .getBook(nid: nid), baseURL: baseURL), accessToken: token, httpMethod: .GET) { (result) in
			switch result {
			case .success(let data):
				guard let books = parseCodable(data: data, codableClass: [MBBook].self) as? [MBBook] else {
					callback(.failure(Errors.Misformat))
					return
				}
				callback(.success(books.first!))
				break
			case .failure(let error):
				callback(.failure(error))
				break
				
			}
		}
	}
	
	
	private func performAsyncRequest(with url: URL, accessToken: String?, httpMethod: HTTPMethod,body: [String:Any]? = nil, callback: @escaping (Result<Data?,Errors>) ->() )  {
		
		let request = NSMutableURLRequest(url: url,
																			cachePolicy: .useProtocolCachePolicy,
																			timeoutInterval: 10.0)
		
		request.httpMethod = httpMethod.rawValue
		request.allHTTPHeaderFields =  [
			"Content-Type": "application/json"
		]
		
		if let accessToken = accessToken {
			request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
		}
		
		if let body = body {
			do {
				let data = try JSONSerialization.data(withJSONObject: body, options: [])
				request.httpBody = data
			} catch {
				fatalError()
			}
		}
		
		let task = URLSession.shared.dataTask(with: request as URLRequest, completionHandler: { (data, res, error) in
			let response = res as? HTTPURLResponse
			switch response?.statusCode {
			case 404:
				callback(.failure(Errors.NotFound))
				return
			case 401:
				callback(.failure(Errors.Unauthorized))
				return
			case 204:
				callback(.failure(Errors.NoContent))
			default:
				break
			}
			
			callback(.success(data))
			return
		})
		task.resume()
		
	}
	
	
	private func getUrl() -> String {
		if devMode {
			return "https://api.magicblox.com/v1"
		}
		return "https://api.magicblox.com/v1"
	}
	
	fileprivate func getURL(for route: Routes, baseURL: String? = nil) -> URL {
			guard let url = URL(string: (baseURL ?? getUrl()).appending(route.url)) else { fatalError() }
			return url
	}
	
	// MARK: - Routes and Keys
	enum Routes {
		case auth
		case getBook(nid: Int)
		
		var url: String {
			switch self {
			case .auth:
				return "/authentication"
			case .getBook(let nid):
				return "/book?nid=\(nid)"
			}
		}
		
	}
	
}


private enum HTTPMethod: String {
	case POST
	case GET
	case PUT
	case DELETE
	case HEAD
}


// MARK:-  Helpers
fileprivate func parseCodable(data: Data?, codableClass: Codable.Type) -> Codable? {
	guard let data = data else { return nil }
	do {
		return try codableClass.init(data: data)
	} catch {
		print(error)
		return nil
	}
}

extension Encodable {
	func toJson() throws -> Data {
		let encoder = JSONEncoder()
		if #available(iOS 10.0, OSX 10.12, tvOS 10.0, watchOS 3.0, *) {
			encoder.dateEncodingStrategy = .iso8601
		}
		return try encoder.encode(self)
	}
}

extension Decodable {
	init(data: Data) throws {
		let decoder = JSONDecoder()
		if #available(iOS 10.0, OSX 10.12, tvOS 10.0, watchOS 3.0, *) {
			decoder.dateDecodingStrategy = .iso8601
		}
		self = try decoder.decode(Self.self, from: data)
	}
}
