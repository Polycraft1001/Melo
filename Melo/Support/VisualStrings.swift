import Foundation

/// Text of the `Visuals` catalogue (rave mode, moving backgrounds). The French text is the key.
func V(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Visuals")
}
