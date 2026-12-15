import Foundation

/// The name this app goes by among LocalSend devices, such as "Cute Apple": two words that are
/// easy to say aloud when someone asks which device is asking to send.
public enum LocalSendAlias {
    public static let maximumLength = 32

    private static let adjectives = [
        "Brave", "Calm", "Clever", "Cozy", "Cute", "Eager", "Fancy", "Gentle", "Happy", "Jolly",
        "Kind", "Lucky", "Merry", "Proud", "Quick", "Silly", "Sunny", "Swift", "Witty", "Zesty",
    ]
    private static let nouns = [
        "Apple", "Banana", "Cherry", "Grape", "Lemon", "Mango", "Melon", "Olive", "Peach", "Pear",
        "Plum", "Berry", "Carrot", "Coconut", "Fig", "Kiwi", "Lime", "Orange", "Papaya", "Pepper",
    ]

    /// A new alias such as "Brave Pear".
    public static func random(using generator: inout some RandomNumberGenerator) -> String {
        "\(adjectives.randomElement(using: &generator)!) \(nouns.randomElement(using: &generator)!)"
    }

    /// The alias the user typed, without spaces around it and cut to the longest allowed; nil
    /// when nothing is left, so the field never leaves the app nameless.
    public static func cleaned(_ typed: String) -> String? {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(maximumLength))
    }
}
