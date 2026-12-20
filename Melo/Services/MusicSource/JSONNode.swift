import Foundation

/// Tiny read-only wrapper to navigate deeply nested, loosely typed JSON
/// (InnerTube responses) without declaring hundreds of Decodable types.
///
/// Every access is safe: a missing key gives an empty node instead of crashing.
struct JSONNode {
    let value: Any?

    init(_ value: Any?) {
        self.value = value
    }

    init(data: Data) throws {
        do {
            value = try JSONSerialization.jsonObject(with: data)
        } catch {
     throw MusicSourceError.decoding
        }
    }

    subscript(key: String) -> JSONNode {
        JSONNode((value as? [String: Any])?[key])
    }

    subscript(index: Int) -> JSONNode {
 guard let array = value as? [Any], array.indices.contains(index) else { return JSONNode(nil) }
 return JSONNode(array[index])
    }

    var string: String? { value as? String }
    var array: [JSONNode] { (value as? [Any])?.map(JSONNode.init) ?? [] }
    var exists: Bool { value != nil && !(value is NSNull) }

    /// All values stored under `key`, anywhere below this node, in document order.
    /// Does not look inside a match (matches are never nested in InnerTube).
    func findAll(_ key: String) -> [JSONNode] {
        var results: [JSONNode] = []
 Self.collect(key, in: value, into: &results)
        return results
    }

    /// First value stored under `key`, anywhere below this node.
    func findFirst(_ key: String) -> JSONNode {
 findAll(key).first ?? JSONNode(nil)
    }

    private static func collect(_ key: String, in value: Any?, into results: inout [JSONNode]) {
        if let dictionary = value as? [String: Any] {
     if let match = dictionary[key] {
  results.append(JSONNode(match))
  return
     }
     for child in dictionary.values { collect(key, in: child, into: &results) }
        } else if let array = value as? [Any] {
            for child in array { collect(key, in: child, into: &results) }
 }
    }
}
