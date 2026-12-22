import Foundation

/// App group shared by the app and the widgets.
///
/// SideStore / AltStore rename it when they re-sign the app (they append the team id), so the real
/// name is read from the provisioning profile embedded in the running bundle.
enum AppGroup {
    static let base = "group.org.francestudent.melo"

    static let identifier: String = {
 var granted = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        if let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
    let profile = try? Data(contentsOf: url) {
     granted = groups(inProfile: profile) + granted
        }
 let names = candidates(from: granted)
        return names.first { container(for: $0) != nil } ?? base
    }()

    /// `false` when the installation did not grant the group: the widgets then stay empty.
    static var isAvailable: Bool { container(for: identifier) != nil }

    static func container(for group: String) -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    }

    /// Same order in the app and in the extension, so that both choose the same group.
    static func candidates(from granted: [String]) -> [String] {
        let ours = Set(granted.filter { $0 == base || $0.hasPrefix(base + ".") })
        return ours.sorted() + (ours.contains(base) ? [] : [base])
    }

    /// A profile is a signed envelope around a readable XML property list.
    static func groups(inProfile data: Data) -> [String] {
        guard let start = data.range(of: Data("<?xml".utf8)),
       let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
       let plist = try? PropertyListSerialization.propertyList(
         from: data.subdata(in: start.lowerBound..<end.upperBound), format: nil) as? [String: Any],
let entitlements = plist["Entitlements"] as? [String: Any] else { return [] }
        return entitlements["com.apple.security.application-groups"] as? [String] ?? []
    }
}
