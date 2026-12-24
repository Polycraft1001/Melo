import Foundation

/// Text of the `Extras` catalogue (radio, blind test, year review, gallery, scrobbling, equalizer).
/// The French text is the key, as in the main catalogue.
func L(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Extras")
}
