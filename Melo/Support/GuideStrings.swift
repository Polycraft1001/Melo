import Foundation

/// Text of the `Guide` catalogue (first launch, advanced settings).
/// The French text is the key, as in the main catalogue.
func guideText(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Guide")
}
