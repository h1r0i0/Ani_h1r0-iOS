#if os(iOS)
import SwiftUI

/// Visual assets and colors must be supplied from an authorized, measured original reference.
/// No new brand, invented logo, or default substitute theme is embedded here.
public struct OriginalWelcomeStyle {
    public struct ButtonStyle {
        public let fill: Color
        public let foreground: Color
        public let cornerRadius: CGFloat
        public let font: Font
        public init(fill: Color, foreground: Color, cornerRadius: CGFloat, font: Font) {
            self.fill = fill
            self.foreground = foreground
            self.cornerRadius = cornerRadius
            self.font = font
        }
    }
    public let background: Color
    public let foreground: Color
    public let accent: Color
    public let titleFont: Font
    public let headingFont: Font
    public let registrationFont: Font
    public let button: (OriginalAuthLayout.Entry) -> ButtonStyle

    public init(background: Color, foreground: Color, accent: Color, titleFont: Font,
                headingFont: Font, registrationFont: Font,
                button: @escaping (OriginalAuthLayout.Entry) -> ButtonStyle) {
        self.background = background
        self.foreground = foreground
        self.accent = accent
        self.titleFont = titleFont
        self.headingFont = headingFont
        self.registrationFont = registrationFont
        self.button = button
    }
}

/// Native iOS implementation of the observed Android 10.5 welcome control hierarchy.
/// Provider and registration actions are injected; this view cannot fake successful authentication.
/// Exact visual parity is gated on real original assets and measured appearance.
public struct OriginalWelcomeView: View {
    public struct Actions {
        public let entry: (OriginalAuthLayout.Entry) -> Void
        public let registration: () -> Void
        public let logo: () -> Void
        public init(entry: @escaping (OriginalAuthLayout.Entry) -> Void,
                    registration: @escaping () -> Void, logo: @escaping () -> Void) {
            self.entry = entry
            self.registration = registration
            self.logo = logo
        }
    }
    private let style: OriginalWelcomeStyle
    private let logo: Image?
    private let providerIcon: (OriginalAuthLayout.Entry) -> Image?
    private let actions: Actions
    @Environment(\.dynamicTypeSize) private var textSize

    public init(style: OriginalWelcomeStyle, logo: Image?,
                providerIcon: @escaping (OriginalAuthLayout.Entry) -> Image?,
                actions: Actions) {
        self.style = style
        self.logo = logo
        self.providerIcon = providerIcon
        self.actions = actions
    }

    public var body: some View {
        GeometryReader { geometry in
            let w = geometry.size.width
            let safe = geometry.safeAreaInsets
            let scale = min(1, w / OriginalAuthLayout.referenceWidth)
            ScrollView {
                if textSize.isAccessibilitySize || w < 340 {
                    accessibleContent
                } else {
                    let fullHeight = max(OriginalAuthLayout.referenceHeight * scale - safe.top - safe.bottom, geometry.size.height)
                    ZStack(alignment: .topLeading) {
                        place(logoButton, at: OriginalAuthLayout.logoFrame, width: w, scale: scale, top: safe.top)
                        place(title, at: OriginalAuthLayout.titleFrame, width: w, scale: scale, top: safe.top)
                        place(heading, at: OriginalAuthLayout.headingFrame, width: w, scale: scale, top: safe.top)
                        ForEach(OriginalAuthLayout.Entry.allCases, id: \.self) { entry in
                            place(entryButton(entry), at: entry.frame, width: w, scale: scale, top: safe.top)
                        }
                        place(registrationButton, at: OriginalAuthLayout.registrationFrame, width: w, scale: scale, top: safe.top, minimumHeight: 44)
                    }
                    .frame(width: w, height: fullHeight, alignment: .topLeading)
                }
            }
        }
        .background(style.background.ignoresSafeArea())
    }

    private func place<V: View>(_ view: V, at frame: OriginalAuthLayout.Frame, width: CGFloat,
                                scale: CGFloat, top: CGFloat, minimumHeight: CGFloat = 0) -> some View {
        let h = max(frame.height * scale, minimumHeight)
        return view
            .frame(width: frame.width * scale, height: h)
            .position(x: (width - OriginalAuthLayout.referenceWidth * scale) / 2 +
                      (frame.x + frame.width / 2) * scale,
                      y: (frame.y + frame.height / 2) * scale - top)
    }

    private var logoButton: some View {
        Button(action: actions.logo) {
            if let logo { logo.resizable().scaledToFit() }
            else { Color.clear.accessibilityHidden(true) }
        }
        .buttonStyle(.plain)
        .disabled(logo == nil)
        .accessibilityHidden(logo == nil)
        .accessibilityLabel("Anixart")
        .accessibilityIdentifier("original.welcome.logo")
    }

    private var title: some View {
        Text("Anixart").font(style.titleFont).foregroundStyle(style.foreground)
            .accessibilityAddTraits(.isHeader)
    }
    private var heading: some View {
        Text("Войти с помощью").font(style.headingFont).foregroundStyle(style.foreground)
            .accessibilityAddTraits(.isHeader)
    }

    private func entryButton(_ entry: OriginalAuthLayout.Entry) -> some View {
        let appearance = style.button(entry)
        return Button { actions.entry(entry) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: appearance.cornerRadius)
                    .fill(appearance.fill)
                Text(entry.rawValue)
                    .font(appearance.font)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 38)
                HStack {
                    if let icon = providerIcon(entry) {
                        icon.resizable().scaledToFit().frame(width: 24, height: 24)
                            .accessibilityHidden(true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
            }
            .foregroundStyle(appearance.foreground)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("original.welcome.\(entry)")
    }

    private var registrationButton: some View {
        Button(action: actions.registration) {
            (Text("Нет профиля? ").foregroundColor(style.foreground) +
             Text("Регистрация").foregroundColor(style.accent))
                .font(style.registrationFont)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("original.welcome.registration")
    }

    private var accessibleContent: some View {
        VStack(spacing: 12) {
            logoButton.frame(width: 112, height: 104)
            title
            heading.padding(.top, 32)
            ForEach(OriginalAuthLayout.Entry.allCases, id: \.self) { entry in
                entryButton(entry)
            }
            registrationButton
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
    }
}
#endif
