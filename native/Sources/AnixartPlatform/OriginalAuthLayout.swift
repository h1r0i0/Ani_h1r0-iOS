import Foundation

/// Logical geometry recorded on the original Android 10.5 at 1170x2532 / 3x.
/// Values describe the observed frame, not an inferred color palette or logo.
public enum OriginalAuthLayout {
    public static let referenceWidth: Double = 390
    public static let referenceHeight: Double = 844
    public struct Frame: Equatable, Sendable {
        public let x: Double, y: Double, width: Double, height: Double
        public init(x: Double, y: Double, width: Double, height: Double) {
            self.x=x; self.y=y; self.width=width; self.height=height
        }
    }
    public enum Entry: String, CaseIterable, Sendable {
        case yandex = "Яндекс", vk = "ВКонтакте", telegram = "Telegram", google = "Google", email = "Почта или никнейм"
        public var frame: Frame {
            let y: Double
            switch self {
            case .yandex: y=316
            case .vk: y=372
            case .telegram: y=428
            case .google: y=484
            case .email: y=560
            }
            return Frame(x:55,y:y,width:280,height:52)
        }
    }
    public static let logoFrame = Frame(x:139,y:176.0/3,width:112,height:104)
    public static let titleFrame = Frame(x:418.0/3,y:512.0/3,width:334.0/3,height:127.0/3)
    public static let headingFrame = Frame(x:55,y:285,width:280,height:19)
    public static let registrationFrame = Frame(x:55,y:612,width:280,height:28)
}
