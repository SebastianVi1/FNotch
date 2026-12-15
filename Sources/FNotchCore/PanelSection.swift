/// A page of the open Panel, chosen from its navbar. Home is the player or Idle view with the
/// Widgets; the others take the whole Panel. The Settings gear is an action, not a section.
public enum PanelSection: String, CaseIterable, Sendable {
    case home
    case airDrop
    case localSend

    /// The name shown for the section's navbar button.
    public var title: String {
        switch self {
        case .home: "Home"
        case .airDrop: "AirDrop"
        case .localSend: "LocalSend"
        }
    }
}
