import Foundation
import XCTest
@testable import EMSCore

func decode<T: Decodable>(_ type: T.Type = T.self, _ json: String, file: StaticString = #filePath, line: UInt = #line) throws -> T {
    try EmsApi.decoder.decode(T.self, from: Data(json.utf8))
}

func encodeText<T: Encodable>(_ value: T) throws -> String {
    let enc = JSONEncoder()
    enc.outputFormatting = [.sortedKeys]
    return String(data: try enc.encode(value), encoding: .utf8)!
}

/// Instant.parse
func instant(_ iso: String) -> Date { EMSTime.parse(iso)! }

func obj(_ json: String) -> JSONObject { JSONValue.parse(json)!.objectValue! }

let wattFmt: (Double) -> String = { "\(Int($0)) W" }
