import Foundation

/// The symbols to pick from for a category of your own. Several categories can use the same one.
public enum CategorySymbol: String, CaseIterable {
    case tag
    case cup = "cup.and.saucer"
    case pawPrint = "pawprint"
    case dumbbell
    case gift
    case gameController = "gamecontroller"
    case book
    case graduationCap = "graduationcap"
    case house
    case wrench = "wrench.adjustable"
    case leaf
    case child = "figure.and.child.holdinghands"
    case shirt = "tshirt"
    case scissors
    case music = "music.note"
    case camera
    case paintPalette = "paintpalette"
    case bicycle
    case fuelPump = "fuelpump"
    case tram
    case pills
    case card = "creditcard"
    case briefcase
    case banknote

    public var systemName: String {
        rawValue
    }

    /// What VoiceOver says.
    public var name: String {
        switch self {
        case .tag: String(localized: .categorySymbolTag)
        case .cup: String(localized: .categorySymbolCup)
        case .pawPrint: String(localized: .categorySymbolPawPrint)
        case .dumbbell: String(localized: .categorySymbolDumbbell)
        case .gift: String(localized: .categorySymbolGift)
        case .gameController: String(localized: .categorySymbolGameController)
        case .book: String(localized: .categorySymbolBook)
        case .graduationCap: String(localized: .categorySymbolGraduationCap)
        case .house: String(localized: .categorySymbolHouse)
        case .wrench: String(localized: .categorySymbolWrench)
        case .leaf: String(localized: .categorySymbolLeaf)
        case .child: String(localized: .categorySymbolChild)
        case .shirt: String(localized: .categorySymbolShirt)
        case .scissors: String(localized: .categorySymbolScissors)
        case .music: String(localized: .categorySymbolMusic)
        case .camera: String(localized: .categorySymbolCamera)
        case .paintPalette: String(localized: .categorySymbolPaintPalette)
        case .bicycle: String(localized: .categorySymbolBicycle)
        case .fuelPump: String(localized: .categorySymbolFuelPump)
        case .tram: String(localized: .categorySymbolTram)
        case .pills: String(localized: .categorySymbolPills)
        case .card: String(localized: .categorySymbolCard)
        case .briefcase: String(localized: .categorySymbolBriefcase)
        case .banknote: String(localized: .categorySymbolBanknote)
        }
    }
}
