import Foundation
import Testing
import UIKit
@testable import Melo

@Suite struct AppGroupTests {
    @Test func readsGroupsFromSignedProfile() {
 let plist = """
 <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict><key>Entitlements</key><dict>
 <key>com.apple.security.application-groups</key>
        <array><string>group.org.francestudent.melo.TEAM123</string></array>
        </dict></dict></plist>
 """
        let data = Data([0x30, 0x82, 0xFF, 0x00]) + Data(plist.utf8) + Data([0x00, 0xFE, 0x12])
        #expect(AppGroup.groups(inProfile: data) == ["group.org.francestudent.melo.TEAM123"])
 #expect(AppGroup.groups(inProfile: Data([1, 2, 3])).isEmpty)
    }

    @Test func prefersOurRenamedGroup() {
        let granted = ["group.other.app", "group.org.francestudent.melo.TEAM123"]
 #expect(AppGroup.candidates(from: granted) == ["group.org.francestudent.melo.TEAM123", AppGroup.base])
        #expect(AppGroup.candidates(from: []) == [AppGroup.base])
    }

    @Test @MainActor func everyIconIsInTheApp() throws {
        let icons = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
        let alternates = try #require(icons["CFBundleAlternateIcons"] as? [String: Any])
        for choice in AppIconChoice.allCases {
     if let name = choice.iconName { #expect(alternates[name] != nil) }
     #expect(UIImage(named: choice.previewName) != nil)
 }
    }
}
