import Foundation

/// Interface languages. English by default, Italian on request (UserDefaults "lang").
enum Lang: String, CaseIterable {
    case en, it

    static var current: Lang {
        Lang(rawValue: UserDefaults.standard.string(forKey: "lang") ?? "") ?? .en
    }
}

/// Text in the chosen language: tr("Convert", "Converti")
func tr(_ en: String, _ it: String) -> String {
    Lang.current == .it ? it : en
}

/// App appearance: follow the system, light or dark (UserDefaults "appearance")
enum Appearance: String, CaseIterable {
    case auto, light, dark

    static var saved: Appearance {
        Appearance(rawValue: UserDefaults.standard.string(forKey: "appearance") ?? "") ?? .auto
    }
}
