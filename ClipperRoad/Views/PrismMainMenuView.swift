import SwiftUI

struct PrismMainMenuView: View {
    
    @StateObject private var viewModel: MainMenuViewModel
    @State private var showLevelSelect = false
    @State private var showGame = false
    @State private var showSettings = false
    @State private var showHelp = false
    @State private var titleOpacity: Double = 0
    @State private var buttonsOffset: CGFloat = 50
    @State private var backgroundParticleOffset: CGFloat = 0
    
    init(viewModel: MainMenuViewModel) {
        self._viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Enhanced background with animated particles
                enhancedBackground
                
                VStack(spacing: 0) {
                    Spacer(minLength: 60)
                    
                    // Logo and title section
                    VStack(spacing: SpectrumLayout.Spacing.xl) {
                        // Enhanced animated ball logo
                        EnhancedBallLogoView()
                        
                        // Animated title with gradient text
                        VStack(spacing: SpectrumLayout.Spacing.sm) {
                            Text("ClipperRoad")
                                .font(.system(size: 34, weight: .semibold, design: .rounded))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.8, green: 0.6, blue: 0.7), // Мягкий розово-лиловый
                                            Color(red: 0.7, green: 0.8, blue: 0.9), // Нежно-голубой
                                            Color(red: 0.8, green: 0.7, blue: 0.8)  // Светло-фиолетовый
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                                .opacity(titleOpacity)
                            
                            Text("Of Line")
                                .font(.system(size: 18, weight: .regular, design: .rounded))
                                .foregroundColor(Color(red: 0.6, green: 0.7, blue: 0.8).opacity(0.8))
                                .opacity(titleOpacity)
                        }
                    }
                    
                    Spacer(minLength: 80)
                    
                    // Enhanced main menu buttons
                    VStack(spacing: SpectrumLayout.Spacing.md) {
                        // Play button - most prominent
                        ModernButton(
                            title: "🚀 Start Playing",
                            style: .primary,
                            action: { playButtonTapped() }
                        )
                        
                        // Levels button
                        ModernButton(
                            title: "🗺️ Levels",
                            style: .tertiary,
                            action: { showLevelSelect = true }
                        )
                        
                        // Settings button
                        ModernButton(
                            title: "⚙️ Settings",
                            style: .tertiary,
                            action: { showSettings = true }
                        )
                    }
                    .offset(y: buttonsOffset)
                    .opacity(buttonsOffset == 0 ? 1 : 0)
                    
                    Spacer(minLength: 60)
                    
                    // Enhanced footer
                    HStack {
                        Button(action: { showHelp = true }) {
                            HStack(spacing: 6) {
                                Image(systemName: "questionmark.circle.fill")
                                Text("Help")
                            }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(SpectrumColors.textOnColor.opacity(0.7))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial, in: Capsule())
                        }
                        
                        Spacer()
                        
                        Text("v1.0.0")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundColor(SpectrumColors.textOnColor.opacity(0.5))
                    }
                    .padding(.horizontal, SpectrumLayout.Spacing.lg)
                    .padding(.bottom, SpectrumLayout.bottomSafeOffset)
                }
                
                // Loading overlay
                if viewModel.isLoading {
                    LoadingOverlayView()
                }
            }
            .navigationDestination(isPresented: $showLevelSelect) {
                PrismLevelSelectView(
                    viewModel: DependencyContainer.shared.levelSelectViewModel
                )
            }
            .navigationDestination(isPresented: $showGame) {
                PrismGameView(
                    viewModel: DependencyContainer.shared.gameViewModel,
                    levelId: viewModel.lastLevelId
                )
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheetView()
            }
            .sheet(isPresented: $showHelp) {
                HelpSheetView()
            }
            .onAppear {
                viewModel.onAppear()
                startEntryAnimations()
            }
        }
    }
    
    // MARK: - Enhanced Background
    
    private var enhancedBackground: some View {
        ZStack {
            // Base gradient
            SpectrumColors.backgroundGradient
                .ignoresSafeArea()
            
            // Animated floating particles
            ForEach(0..<8, id: \.self) { index in
                Circle()
                    .fill(SpectrumColors.accentYellow.opacity(0.1))
                    .frame(width: CGFloat.random(in: 20...40))
                    .position(
                        x: CGFloat.random(in: 50...350),
                        y: CGFloat.random(in: 100...700) + backgroundParticleOffset
                    )
                    .blur(radius: 2)
            }
            
            // Subtle overlay gradient
            LinearGradient(
                colors: [
                    Color.clear,
                    SpectrumColors.strokeDark.opacity(0.1),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
        .onAppear {
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                backgroundParticleOffset = -800
            }
        }
    }
    
    // MARK: - Entry Animations
    
    private func startEntryAnimations() {
        // Title fade in
        withAnimation(.easeOut(duration: 1.0).delay(0.5)) {
            titleOpacity = 1.0
        }
        
        // Buttons slide up
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(1.0)) {
            buttonsOffset = 0
        }
    }
    
    
    private func playButtonTapped() {
        // Navigate directly to the current active level
        showGame = true
    }
}

// MARK: - Enhanced Ball Logo Animation

struct EnhancedBallLogoView: View {
    
    @State private var ballOffset: CGFloat = -100
    @State private var ballRotation: Double = 0
    @State private var showGlow = false
    @State private var portalScale: CGFloat = 1.0
    @State private var orbitalRotation: Double = 0
    
    var body: some View {
        ZStack {
            // Multi-layered portal effect
            ForEach(0..<3, id: \.self) { layer in
                Circle()
                    .stroke(
                        AngularGradient(
                            colors: [
                                SpectrumColors.accentYellow.opacity(0.6),
                                SpectrumColors.brandRed.opacity(0.4),
                                SpectrumColors.accentYellow.opacity(0.6)
                            ],
                            center: .center
                        ),
                        lineWidth: 2
                    )
                    .frame(width: 120 + CGFloat(layer * 20))
                    .scaleEffect(portalScale + CGFloat(layer) * 0.1)
                    .rotationEffect(.degrees(orbitalRotation + Double(layer * 120)))
                    .opacity(0.7 - Double(layer) * 0.2)
                    .blur(radius: CGFloat(layer + 1))
            }
            
            // Central glow effect
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            SpectrumColors.accentYellow.opacity(0.4),
                            SpectrumColors.brandRed.opacity(0.2),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 10,
                        endRadius: 80
                    )
                )
                .frame(width: 160, height: 160)
                .scaleEffect(showGlow ? 1.2 : 0.8)
                .blur(radius: 8)
            
            // Enhanced ball with multiple layers
            ZStack {
                // Ball shadow
                Circle()
                    .fill(Color.black.opacity(0.3))
                    .frame(width: 52, height: 52)
                    .offset(x: 2, y: 4)
                    .blur(radius: 4)
                
                // Main ball
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white,
                                SpectrumColors.strokeLight.opacity(0.9),
                                SpectrumColors.bgSecondary.opacity(0.6)
                            ],
                            center: .topLeading,
                            startRadius: 5,
                            endRadius: 35
                        )
                    )
                    .frame(width: 48, height: 48)
                
                // Ball highlight
                Circle()
                    .fill(Color.white.opacity(0.8))
                    .frame(width: 12, height: 12)
                    .offset(x: -8, y: -8)
                    .blur(radius: 1)
            }
            .offset(y: ballOffset)
            .rotationEffect(.degrees(ballRotation))
            .shadow(
                color: SpectrumColors.accentYellow.opacity(0.5),
                radius: showGlow ? 12 : 6,
                x: 0,
                y: 0
            )
        }
        .onAppear {
            startEnhancedLogoAnimation()
        }
    }
    
    private func startEnhancedLogoAnimation() {
        // Initial dramatic drop
        withAnimation(.easeOut(duration: 0.8)) {
            ballOffset = 0
            ballRotation = 720 // Double spin
        }
        
        // Portal activation
        withAnimation(.easeInOut(duration: 0.5).delay(0.3)) {
            portalScale = 1.1
        }
        
        // Glow activation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                showGlow = true
            }
        }
        
        // Continuous orbital rotation
        withAnimation(.linear(duration: 8.0).repeatForever(autoreverses: false)) {
            orbitalRotation = 360
        }
        
        // Gentle floating animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                ballOffset = -12
                portalScale = 0.95
            }
        }
    }
}

// MARK: - Modern Button Component

struct ModernButton: View {
    let title: String
    let style: ModernButtonStyle
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                
                if style == .primary {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(backgroundGradient)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .overlay(
                RoundedRectangle(cornerRadius: 28)
                    .stroke(borderGradient, lineWidth: 1)
            )
            .shadow(
                color: shadowColor,
                radius: isPressed ? 4 : 8,
                x: 0,
                y: isPressed ? 2 : 4
            )
            .scaleEffect(isPressed ? 0.96 : 1.0)
        }
        .frame(maxWidth: 300)
        .buttonStyle(PlainButtonStyle())
        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.15)) {
                isPressed = pressing
            }
        }, perform: {})
    }
    
    private var backgroundGradient: LinearGradient {
        switch style {
        case .primary:
            return LinearGradient(
                colors: [
                    Color.red.opacity(0.8), // Красный
                    Color.red.opacity(0.6)  // Более темный красный
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .secondary:
            return LinearGradient(
                colors: [
                    Color(red: 0.8, green: 0.9, blue: 0.8).opacity(0.8), // Мягкий мятный
                    Color(red: 0.9, green: 0.8, blue: 0.7).opacity(0.6)  // Нежно-персиковый
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .tertiary:
            return LinearGradient(
                colors: [
                    Color(red: 0.9, green: 0.8, blue: 0.8).opacity(0.15), // Светло-розовый
                    Color(red: 0.8, green: 0.8, blue: 0.9).opacity(0.05)  // Светло-лиловый
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var borderGradient: LinearGradient {
        switch style {
        case .primary:
            return LinearGradient(
                colors: [
                    Color.orange.opacity(0.6), // Оранжевая граница для красной кнопки
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .secondary:
            return LinearGradient(
                colors: [
                    SpectrumColors.strokeLight.opacity(0.4),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .tertiary:
            return LinearGradient(
                colors: [
                    SpectrumColors.strokeLight.opacity(0.3),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var shadowColor: Color {
        switch style {
        case .primary:
            return SpectrumColors.brandRed.opacity(0.4)
        case .secondary:
            return SpectrumColors.bgSecondary.opacity(0.3)
        case .tertiary:
            return Color.black.opacity(0.2)
        }
    }
}

enum ModernButtonStyle {
    case primary
    case secondary
    case tertiary
}

// MARK: - Loading Overlay

struct LoadingOverlayView: View {
    
    @State private var rotation: Double = 0
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: SpectrumLayout.Spacing.md) {
                // Spinning portal
                Circle()
                    .stroke(
                        AngularGradient(
                            colors: [SpectrumColors.accentYellow, SpectrumColors.brandRed, SpectrumColors.accentYellow],
                            center: .center
                        ),
                        lineWidth: 4
                    )
                    .frame(width: 40, height: 40)
                    .rotationEffect(.degrees(rotation))
                    .animation(
                        Animation.linear(duration: 1.0).repeatForever(autoreverses: false),
                        value: rotation
                    )
                
                Text("Loading...")
                    .font(SpectrumTypography.bodyStyle)
                    .foregroundColor(SpectrumColors.textOnColor)
            }
            .spectrumHUD()
            .padding(SpectrumLayout.Spacing.lg)
        }
        .onAppear {
            rotation = 360
        }
    }
}

// MARK: - Settings Sheet

struct SettingsSheetView: View {
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = DependencyContainer.shared.settingsViewModel
    @State private var showResetConfirmation = false
    
    var body: some View {
        NavigationView {
            ZStack {
                SpectrumColors.backgroundGradient
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: SpectrumLayout.Spacing.lg) {
                        
                        // SFX Volume
                        VStack(alignment: .leading, spacing: SpectrumLayout.Spacing.sm) {
                            HStack {
                                Text("Sound Effects")
                                    .font(SpectrumTypography.bodyStyle)
                                    .foregroundColor(SpectrumColors.textOnColor)
                                
                                Spacer()
                                
                                Button("Test") {
                                    viewModel.playTestSound()
                                }
                                .font(SpectrumTypography.captionStyle)
                                .foregroundColor(SpectrumColors.accentYellow)
                            }
                            
                            Slider(value: $viewModel.sfxVolume, in: 0...1, step: 0.1)
                                .accentColor(SpectrumColors.brandRed)
                                .onChange(of: viewModel.sfxVolume) { _ in
                                    viewModel.saveSfxVolume()
                                }
                        }
                        .padding()
                        .spectrumHUD()
                        
                        // Haptics
                        VStack(spacing: SpectrumLayout.Spacing.sm) {
                            Toggle("Haptic Feedback", isOn: $viewModel.hapticsEnabled)
                                .font(SpectrumTypography.bodyStyle)
                                .foregroundColor(SpectrumColors.textOnColor)
                                .toggleStyle(SwitchToggleStyle(tint: SpectrumColors.brandRed))
                                .onChange(of: viewModel.hapticsEnabled) { _ in
                                    viewModel.saveHapticsEnabled()
                                }
                        }
                        .padding()
                        .spectrumHUD()
                        
                        // Zone Arrows
                        VStack(spacing: SpectrumLayout.Spacing.sm) {
                            Toggle("Zone Indicators", isOn: $viewModel.zoneArrowsEnabled)
                                .font(SpectrumTypography.bodyStyle)
                                .foregroundColor(SpectrumColors.textOnColor)
                                .toggleStyle(SwitchToggleStyle(tint: SpectrumColors.brandRed))
                                .onChange(of: viewModel.zoneArrowsEnabled) { _ in
                                    viewModel.saveZoneArrowsEnabled()
                                }
                        }
                        .padding()
                        .spectrumHUD()
                        
                        // Input Debounce
                        VStack(alignment: .leading, spacing: SpectrumLayout.Spacing.sm) {
                            Text("Input Sensitivity")
                                .font(SpectrumTypography.bodyStyle)
                                .foregroundColor(SpectrumColors.textOnColor)
                            
                            Picker("Debounce", selection: $viewModel.inputDebounceMs) {
                                Text("Fast (200ms)").tag(200)
                                Text("Normal (225ms)").tag(225)
                                Text("Slow (250ms)").tag(250)
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            .onChange(of: viewModel.inputDebounceMs) { _ in
                                viewModel.saveInputDebounce()
                            }
                        }
                        .padding()
                        .spectrumHUD()
                        
                        // Reset Progress
                        Button("Reset All Progress") {
                            showResetConfirmation = true
                        }
                        .spectrumButton(style: .danger)
                        .frame(maxWidth: 280)
                    }
                    .padding(SpectrumLayout.Spacing.lg)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(SpectrumColors.brandRed)
                }
            }
        }
        .alert("Reset Progress", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                viewModel.resetProgress()
                dismiss()
            }
        } message: {
            Text("This will delete all your progress and cannot be undone.")
        }
    }
}

// MARK: - Help Sheet

struct HelpSheetView: View {
    
    @Environment(\.dismiss) private var dismiss
    
    private let helpSections = [
        HelpSection(
            title: "Controls",
            description: "Tap screen quadrants to change gravity direction",
            icon: "hand.tap"
        ),
        HelpSection(
            title: "Portals",
            description: "Yellow rings teleport the ball while preserving momentum",
            icon: "circle.dotted"
        ),
        HelpSection(
            title: "Platforms",
            description: "Moving platforms follow predictable patterns",
            icon: "minus"
        ),
        HelpSection(
            title: "Keys & Doors",
            description: "Collect all keys to open doors",
            icon: "key"
        ),
        HelpSection(
            title: "Spikes",
            description: "Red spikes are deadly - avoid them!",
            icon: "triangle"
        )
    ]
    
    var body: some View {
        NavigationView {
            ZStack {
                SpectrumColors.backgroundGradient
                    .ignoresSafeArea()
                
                ScrollView {
                    LazyVStack(spacing: SpectrumLayout.Spacing.lg) {
                        ForEach(helpSections) { section in
                            HelpCardView(section: section)
                        }
                    }
                    .padding(SpectrumLayout.Spacing.lg)
                }
            }
            .navigationTitle("How to Play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(SpectrumColors.brandRed)
                }
            }
        }
    }
}

struct HelpSection: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let icon: String
}

struct HelpCardView: View {
    let section: HelpSection
    
    var body: some View {
        HStack(spacing: SpectrumLayout.Spacing.md) {
            Image(systemName: section.icon)
                .font(.title2)
                .foregroundColor(SpectrumColors.accentYellow)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: SpectrumLayout.Spacing.xs) {
                Text(section.title)
                    .font(SpectrumTypography.buttonStyle)
                    .foregroundColor(SpectrumColors.textOnColor)
                
                Text(section.description)
                    .font(SpectrumTypography.bodyStyle)
                    .foregroundColor(SpectrumColors.strokeLight)
                    .multilineTextAlignment(.leading)
            }
            
            Spacer()
        }
        .padding(SpectrumLayout.Spacing.md)
        .spectrumHUD()
    }
}

// MARK: - Preview

struct PrismMainMenuView_Previews: PreviewProvider {
    static var previews: some View {
        PrismMainMenuView(
            viewModel: DependencyContainer.shared.mainMenuViewModel
        )
    }
}
