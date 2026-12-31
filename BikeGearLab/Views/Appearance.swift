import SwiftUI
import UIKit

extension ComparisonModel.Theme {
    var label: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "Default"
        }
    }

    fileprivate var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: .unspecified
        }
    }
}

/// Applies the theme to the whole window, so every screen inherits it. SwiftUI's
/// `preferredColorScheme(nil)` doesn't reliably go back to following the phone.
struct WindowTheme: UIViewRepresentable {
    let theme: ComparisonModel.Theme

    func makeUIView(context: Context) -> WindowThemeView { WindowThemeView() }

    func updateUIView(_ view: WindowThemeView, context: Context) {
        view.style = theme.interfaceStyle
    }
}

final class WindowThemeView: UIView {
    var style = UIUserInterfaceStyle.unspecified {
        didSet { window?.overrideUserInterfaceStyle = style }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        window?.overrideUserInterfaceStyle = style
    }
}

extension BikeSlot {
    var color: Color { self == .a ? Color(.bikeA) : Color(.bikeB) }

    /// Each smaller chainring uses a lighter shade.
    func ringColor(at index: Int) -> Color {
        switch (self, index) {
        case (_, 0): color
        case (.a, 1): Color(.bikeARing2)
        case (.a, _): Color(.bikeARing3)
        case (.b, 1): Color(.bikeBRing2)
        case (.b, _): Color(.bikeBRing3)
        }
    }
}

/// A short confirmation that clears itself. It always takes up one line, so nothing moves.
struct TransientMessage: View {
    @Binding var text: String?

    var body: some View {
        Text(text ?? " ")
            .accessibilityHidden(text == nil)
            .task(id: text) {
                guard let text else { return }
                AccessibilityNotification.Announcement(text).post()
                try? await Task.sleep(for: .seconds(2.4))
                if !Task.isCancelled { self.text = nil }
            }
    }
}
