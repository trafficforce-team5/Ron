import SwiftUI

struct PrismMainMenuView: View {
    
    @StateObject private var viewModel: MainMenuViewModel
    @State private var showLevelSelect = false
    @State private var showSettings = false
    @State private var showHelp = false
    
    init(viewModel: MainMenuViewModel) {
        self._viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                SpectrumColors.backgroundGradient
                    .ignoresSafeArea()
                
                VStack(spacing: SpectrumLayout.Spacing.xl) {
                    Spacer()
                    
                    // Logo and title
                    VStack(spacing: SpectrumLayout.Spacing.md) {
                        // Animated ball logo
                        BallLogoView()
                        
                        Text("ClipperRoad: Of Line")
                            .font(SpectrumTypography.titleStyle)
                            .foregroundColor(SpectrumColors.brandRed)
                            .multilineTextAlignment(.center)
                    }
                    
                    Spacer()
                    
                    // Main menu buttons
                    VStack(spacing: SpectrumLayout.Spacing.lg) {
                        
                        // Play button
                        Button(action: {
                            print("Play button tapped")
                            playButtonTapped()
                        }) {
                            Text("Play")
                        }
                        .spectrumButton()
                        .frame(maxWidth: 280)
                        
                        // Levels button
                        Button(action: {
                            print("Levels button tapped")
                            showLevelSelect = true
                        }) {
                            Text("Levels")
                        }
                        .spectrumButton()
                        .frame(maxWidth: 280)
                        
                        // Settings button
                        Button(action: {
                            print("Settings button tapped")
                            showSettings = true
                        }) {
                            Text("Settings")
                        }
                        .spectrumButton(style: .secondary)
                        .frame(maxWidth: 280)
                    }
                    
                    Spacer()
                    
                    // Help and version
                    HStack {
                        Button("? Help") {
                            showHelp = true
                        }
                        .font(SpectrumTypography.captionStyle)
                        .foregroundColor(SpectrumColors.strokeLight)
                        
                        Spacer()
                        
                        Text("v1.0.0")
                            .font(SpectrumTypography.captionStyle)
                            .foregroundColor(SpectrumColors.strokeLight)
                    }
                    .padding(.horizontal, SpectrumLayout.Spacing.lg)
                    .padding(.bottom, SpectrumLayout.bottomSafeOffset)
                }
                .padding(.horizontal, SpectrumLayout.Spacing.lg)
                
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
            .sheet(isPresented: $showSettings) {
                SettingsSheetView()
            }
            .sheet(isPresented: $showHelp) {
                HelpSheetView()
            }
            .onAppear {
                viewModel.onAppear()
            }
        }
    }
    
    
    private func playButtonTapped() {
        print("playButtonTapped called")
        print("Current showLevelSelect: \(showLevelSelect)")
        // Navigate to the last level or first uncompleted level
        showLevelSelect = true
        print("Set showLevelSelect to: \(showLevelSelect)")
    }
}

// MARK: - Ball Logo Animation

struct BallLogoView: View {
    
    @State private var ballOffset: CGFloat = -100
    @State private var ballRotation: Double = 0
    @State private var showGlow = false
    
    var body: some View {
        ZStack {
            // Portal effect background
            Circle()
                .fill(SpectrumColors.accentYellow.opacity(showGlow ? 0.3 : 0.1))
                .frame(width: 120, height: 120)
                .scaleEffect(showGlow ? 1.2 : 1.0)
                .blur(radius: showGlow ? 8 : 4)
                .animation(
                    Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true),
                    value: showGlow
                )
            
            // Ball
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white, SpectrumColors.strokeLight],
                        center: .topLeading,
                        startRadius: 5,
                        endRadius: 30
                    )
                )
                .frame(width: 48, height: 48)
                .shadow(
                    color: SpectrumShadow.GameObjects.color,
                    radius: SpectrumShadow.GameObjects.radius,
                    x: SpectrumShadow.GameObjects.x,
                    y: SpectrumShadow.GameObjects.y
                )
                .offset(y: ballOffset)
                .rotationEffect(.degrees(ballRotation))
        }
        .onAppear {
            startLogoAnimation()
        }
    }
    
    private func startLogoAnimation() {
        // Initial drop animation
        withAnimation(.easeOut(duration: 0.8)) {
            ballOffset = 0
            ballRotation = 360
        }
        
        // Glow effect
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            showGlow = true
        }
        
        // Continuous gentle bounce
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(
                Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true)
            ) {
                ballOffset = -8
            }
        }
    }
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
