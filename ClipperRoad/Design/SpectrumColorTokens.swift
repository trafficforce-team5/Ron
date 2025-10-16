import SwiftUI
import UIKit

// MARK: - RAL Color Tokens

struct SpectrumColors {
    
    // MARK: - Primary RAL Colors (sRGB approximations)
    
    /// RAL 5015 Sky blue - Main background layer
    static let bgPrimary = Color(red: 0.0, green: 0.482, blue: 0.733) // #007BBB
    
    /// RAL 5012 Light blue - Secondary background, gradients
    static let bgSecondary = Color(red: 0.165, green: 0.498, blue: 0.741) // #2A7FBD
    
    /// RAL 1026 Luminous yellow - Accent elements (portals, keys, finish)
    static let accentYellow = Color(red: 0.961, green: 1.0, blue: 0.0) // #F5FF00
    
    /// RAL 3020 Traffic red - Primary CTA, HUD numbers, danger
    static let brandRed = Color(red: 0.8, green: 0.0, blue: 0.0) // #CC0000
    
    /// RAL 3024 Luminous red - Active/pressed state glow
    static let brandRedGlow = Color(red: 1.0, green: 0.169, blue: 0.169) // #FF2B2B
    
    // MARK: - Neutral Colors
    
    /// Text on colored backgrounds
    static let textOnColor = Color.white // #FFFFFF
    
    /// Dark strokes and shadows
    static let strokeDark = Color.black.opacity(0.5) // #000000 @ 40-55%
    
    /// Light strokes and highlights
    static let strokeLight = Color.white.opacity(0.3) // #FFFFFF @ 30%
    
    /// HUD surface with blur
    static let hudSurface = Color.white.opacity(0.1) // #FFFFFF @ 8-12%
    
    // MARK: - Gradient Definitions
    
    /// Main background gradient (dark bottom to light top)
    static let backgroundGradient = LinearGradient(
        colors: [bgSecondary, bgPrimary],
        startPoint: .bottom,
        endPoint: .top
    )
    
    /// Reverse gradient for special effects
    static let reverseBackgroundGradient = LinearGradient(
        colors: [bgPrimary, bgSecondary],
        startPoint: .bottom,
        endPoint: .top
    )
    
    // MARK: - Game Object Colors
    
    /// Platform colors (lighter variations of background)
    static let platformLight = Color(red: 0.2, green: 0.6, blue: 0.8) // Lighter than bgPrimary
    static let platformMedium = Color(red: 0.1, green: 0.5, blue: 0.7) // Between bg colors
    
    /// Wall colors
    static let wallPrimary = platformLight
    static let wallSecondary = platformMedium
    
    // MARK: - UI State Colors
    
    /// Button states
    struct Button {
        static let defaultRed = brandRed
        static let pressedRed = brandRedGlow
        static let disabledRed = brandRed.opacity(0.4)
        static let textDefault = textOnColor
        static let textDisabled = textOnColor.opacity(0.6)
    }
    
    /// Level status colors
    struct LevelStatus {
        static let locked = Color.gray.opacity(0.5)
        static let unlocked = strokeLight
        static let completed = brandRed
        static let gold = accentYellow
    }
}

// MARK: - Typography Tokens

struct SpectrumTypography {
    
    // MARK: - Font Definitions
    
    /// System font family (SF Pro)
    static let systemFont = "SF Pro"
    static let systemRoundedFont = "SF Pro Rounded"
    
    // MARK: - Font Sizes
    
    struct Size {
        static let title: CGFloat = 32        // Main menu title
        static let subtitle: CGFloat = 28     // World titles
        static let button: CGFloat = 19       // CTA buttons
        static let body: CGFloat = 17         // Regular text
        static let hudNumbers: CGFloat = 17   // HUD counters
        static let caption: CGFloat = 15      // Small text
    }
    
    // MARK: - Font Weights
    
    struct Weight {
        static let title = Font.Weight.semibold
        static let subtitle = Font.Weight.semibold
        static let button = Font.Weight.semibold
        static let body = Font.Weight.medium
        static let caption = Font.Weight.regular
    }
    
    // MARK: - Predefined Styles
    
    static let titleStyle = Font.custom(systemRoundedFont, size: Size.title).weight(Weight.title)
    static let subtitleStyle = Font.custom(systemFont, size: Size.subtitle).weight(Weight.subtitle)
    static let buttonStyle = Font.custom(systemFont, size: Size.button).weight(Weight.button)
    static let bodyStyle = Font.custom(systemFont, size: Size.body).weight(Weight.body)
    static let hudStyle = Font.custom(systemFont, size: Size.hudNumbers).weight(Weight.body)
    static let captionStyle = Font.custom(systemFont, size: Size.caption).weight(Weight.caption)
}

// MARK: - Layout Tokens

struct SpectrumLayout {
    
    // MARK: - Grid System
    
    /// Base module for consistent spacing
    static let baseModule: CGFloat = 8
    
    /// Game tile size
    static let tileSize: CGFloat = 48
    
    // MARK: - Spacing
    
    struct Spacing {
        static let xs: CGFloat = baseModule / 2    // 4pt
        static let sm: CGFloat = baseModule        // 8pt
        static let md: CGFloat = baseModule * 2    // 16pt
        static let lg: CGFloat = baseModule * 3    // 24pt
        static let xl: CGFloat = baseModule * 4    // 32pt
        static let xxl: CGFloat = baseModule * 6   // 48pt
    }
    
    // MARK: - Touch Targets
    
    /// Minimum touch target size
    static let minTouchTarget: CGFloat = 44
    
    /// Button height
    static let buttonHeight: CGFloat = 56
    
    /// Level selection button size
    static let levelButtonSize: CGFloat = 56
    
    // MARK: - Safe Areas
    
    /// Bottom safe area consideration for Home Indicator
    static let bottomSafeOffset: CGFloat = 58
    
    /// Top safe area for Dynamic Island/Notch
    static let topSafeOffset: CGFloat = 20
    
    // MARK: - Corner Radius
    
    struct CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let button: CGFloat = 28  // Half of button height for capsule
        static let level: CGFloat = 28   // Half of level button size for circle
    }
}

// MARK: - Animation Tokens

struct SpectrumAnimation {
    
    // MARK: - Duration
    
    struct Duration {
        static let instant: Double = 0.0
        static let fast: Double = 0.15
        static let normal: Double = 0.25
        static let slow: Double = 0.4
        static let transition: Double = 0.2  // Screen transitions
    }
    
    // MARK: - Curves
    
    static let easeInOut = Animation.easeInOut(duration: Duration.normal)
    static let easeOut = Animation.easeOut(duration: Duration.fast)
    static let spring = Animation.spring(response: 0.4, dampingFraction: 0.8, blendDuration: 0)
    
    // MARK: - Button Animations
    
    struct Button {
        static let pressScale: CGFloat = 0.96
        static let pressDuration: Double = 0.15
    }
    
    // MARK: - Game Animations
    
    struct Game {
        static let portalTwirl: Double = 0.12
        static let doorOpen: Double = 0.2
        static let ballBounce: Double = 0.06
        static let gravityIndicator: Double = 0.12
    }
}

// MARK: - Shadow Tokens

struct SpectrumShadow {
    
    struct Button {
        static let color = Color.black.opacity(0.2)
        static let radius: CGFloat = 8
        static let x: CGFloat = 0
        static let y: CGFloat = 2
    }
    
    struct Modal {
        static let color = Color.black.opacity(0.25)
        static let radius: CGFloat = 24
        static let x: CGFloat = 0
        static let y: CGFloat = 6
    }
    
    struct GameObjects {
        static let color = Color.black.opacity(0.15)
        static let radius: CGFloat = 4
        static let x: CGFloat = 0
        static let y: CGFloat = 2
    }
}

// MARK: - Accessibility Helpers

extension Color {
    
    /// Ensures proper contrast for text readability
    func contrastingTextColor() -> Color {
        // Simple heuristic - in a real app, you'd calculate luminance
        if self == SpectrumColors.brandRed || self == SpectrumColors.brandRedGlow {
            return SpectrumColors.textOnColor
        }
        return Color.primary
    }
    
    /// Creates a color with specified opacity while maintaining accessibility
    func accessibleOpacity(_ opacity: Double) -> Color {
        return self.opacity(max(0.3, opacity)) // Minimum opacity for visibility
    }
}

// MARK: - Design System Extensions

extension View {
    
    /// Applies the standard background gradient
    func spectrumBackground() -> some View {
        self.background(SpectrumColors.backgroundGradient)
    }
    
    /// Applies standard button styling
    func spectrumButton(style: SpectrumButtonStyle = .primary) -> some View {
        self.modifier(SpectrumButtonModifier(style: style))
    }
    
    /// Applies HUD styling with blur
    func spectrumHUD() -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: SpectrumLayout.CornerRadius.large)
                    .fill(.ultraThinMaterial)
            )
    }
}

// MARK: - Button Styles

enum SpectrumButtonStyle {
    case primary
    case secondary
    case danger
}

struct SpectrumButtonModifier: ViewModifier {
    let style: SpectrumButtonStyle
    
    func body(content: Content) -> some View {
        content
            .frame(height: SpectrumLayout.buttonHeight)
            .padding(.horizontal)
            .background(backgroundColor)
            .foregroundColor(textColor)
            .clipShape(Capsule())
            .shadow(
                color: SpectrumShadow.Button.color,
                radius: SpectrumShadow.Button.radius,
                x: SpectrumShadow.Button.x,
                y: SpectrumShadow.Button.y
            )
    }
    
    private var backgroundColor: Color {
        switch style {
        case .primary:
            return SpectrumColors.brandRed
        case .secondary:
            return SpectrumColors.strokeLight.opacity(0.5)
        case .danger:
            return SpectrumColors.brandRed
        }
    }
    
    private var textColor: Color {
        return SpectrumColors.textOnColor
    }
}
