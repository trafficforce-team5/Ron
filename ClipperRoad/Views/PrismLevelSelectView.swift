import SwiftUI

struct PrismLevelSelectView: View {
    
    @StateObject private var viewModel: LevelSelectViewModel
    @State private var showGame = false
    @State private var selectedLevelId: String?
    @State private var backgroundParticleOffset: CGFloat = 0
    @State private var contentOpacity: Double = 0
    @State private var titleScale: CGFloat = 0.8
    @Environment(\.dismiss) private var dismiss
    @Environment(\.presentationMode) var presentationMode
    
    init(viewModel: LevelSelectViewModel) {
        self._viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        ZStack {
            // Enhanced animated background
            enhancedBackground
            
            VStack(spacing: 0) {
                if viewModel.isLoading {
                    Spacer()
                    ModernLoadingView()
                    Spacer()
                } else if viewModel.worlds.isEmpty {
                    Spacer()
                    ModernEmptyStateView(onRetry: { viewModel.load() })
                    Spacer()
                } else {
                    // Modern header with animated title
                    VStack(spacing: SpectrumLayout.Spacing.lg) {
                        Text("Choose Your Challenge")
                            .font(.system(size: 24, weight: .medium, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.7, green: 0.8, blue: 0.9).opacity(0.8), // Нежно-голубой
                                        Color(red: 0.8, green: 0.7, blue: 0.9).opacity(0.7), // Мягкий лавандовый
                                        Color(red: 0.8, green: 0.9, blue: 0.8).opacity(0.6)  // Мягкий мятный
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 1)
                            .scaleEffect(titleScale)
                            .opacity(contentOpacity)
                    }
                    .padding(.top, SpectrumLayout.Spacing.lg)
                    
                    // Enhanced world selection tabs
                    ModernWorldTabsView(
                        worlds: viewModel.worlds,
                        selectedWorld: $viewModel.selectedWorld,
                        onWorldSelected: viewModel.selectWorld
                    )
                    .padding(.top, SpectrumLayout.Spacing.md)
                    .opacity(contentOpacity)
                    
                    // Enhanced world progress
                    if viewModel.selectedWorld < viewModel.worlds.count {
                        let currentWorld = viewModel.worlds[viewModel.selectedWorld]
                        ModernWorldProgressView(world: currentWorld)
                            .padding(.horizontal, SpectrumLayout.Spacing.lg)
                            .padding(.vertical, SpectrumLayout.Spacing.md)
                            .opacity(contentOpacity)
                    }
                    
                    // Enhanced level grid
                    if viewModel.selectedWorld < viewModel.worlds.count {
                        let currentWorld = viewModel.worlds[viewModel.selectedWorld]
                        ModernLevelGridView(
                            levels: currentWorld.levels,
                            isWorldUnlocked: currentWorld.isUnlocked,
                            onLevelTapped: { levelId in
                                selectedLevelId = levelId
                                showGame = true
                            }
                        )
                        .opacity(contentOpacity)
                    } else {
                        Spacer()
                    }
                }
            }
            
            if viewModel.isLoading {
                ModernLoadingOverlay()
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                ModernBackButton()
            }
        }
        .navigationDestination(isPresented: $showGame) {
            if let levelId = selectedLevelId {
                PrismGameView(
                    viewModel: DependencyContainer.shared.gameViewModel,
                    levelId: levelId,
                    onMainMenu: {
                        // Force close both game and level select screens
                        showGame = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                )
            }
        }
        .onAppear {
            viewModel.load()
            startEntryAnimations()
        }
        .onChange(of: showGame) { newValue in
            // Reload levels when returning from game
            if !newValue {
                viewModel.load()
            }
        }
    }
    
    // MARK: - Enhanced Background
    
    private var enhancedBackground: some View {
        ZStack {
            // Base gradient
            SpectrumColors.backgroundGradient
                .ignoresSafeArea()
            
            // Floating geometric shapes
            ForEach(0..<12, id: \.self) { index in
                Group {
                    if index % 3 == 0 {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        SpectrumColors.accentYellow.opacity(0.08),
                                        SpectrumColors.brandRed.opacity(0.05)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    } else if index % 3 == 1 {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        SpectrumColors.accentYellow.opacity(0.08),
                                        SpectrumColors.brandRed.opacity(0.05)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    } else {
                        Diamond()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        SpectrumColors.accentYellow.opacity(0.08),
                                        SpectrumColors.brandRed.opacity(0.05)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                }
                .frame(
                    width: CGFloat.random(in: 15...35),
                    height: CGFloat.random(in: 15...35)
                )
                .position(
                    x: CGFloat.random(in: 30...380),
                    y: CGFloat.random(in: 100...800) + backgroundParticleOffset
                )
                .rotationEffect(Angle.degrees(Double.random(in: 0...360)))
                .blur(radius: 1.5)
            }
            
            // Subtle radial overlay
            RadialGradient(
                colors: [
                    Color.clear,
                    SpectrumColors.strokeDark.opacity(0.05),
                    Color.clear
                ],
                center: .center,
                startRadius: 100,
                endRadius: 400
            )
            .ignoresSafeArea()
        }
        .onAppear {
            withAnimation(.linear(duration: 25).repeatForever(autoreverses: false)) {
                backgroundParticleOffset = -900
            }
        }
    }
    
    // MARK: - Entry Animations
    
    private func startEntryAnimations() {
        // Title scale and fade in
        withAnimation(.spring(response: 0.8, dampingFraction: 0.7).delay(0.3)) {
            titleScale = 1.0
        }
        
        // Content fade in
        withAnimation(.easeOut(duration: 1.0).delay(0.5)) {
            contentOpacity = 1.0
        }
    }
}

// MARK: - Diamond Shape

struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        
        path.move(to: CGPoint(x: center.x, y: center.y - radius))
        path.addLine(to: CGPoint(x: center.x + radius, y: center.y))
        path.addLine(to: CGPoint(x: center.x, y: center.y + radius))
        path.addLine(to: CGPoint(x: center.x - radius, y: center.y))
        path.closeSubpath()
        
        return path
    }
}

// MARK: - Modern Loading Components

struct ModernLoadingView: View {
    @State private var rotation: Double = 0
    
    var body: some View {
        VStack(spacing: SpectrumLayout.Spacing.lg) {
            // Spinning portal rings
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(
                            AngularGradient(
                                colors: [
                                    SpectrumColors.accentYellow.opacity(0.8),
                                    SpectrumColors.brandRed.opacity(0.6),
                                    SpectrumColors.accentYellow.opacity(0.8)
                                ],
                                center: .center
                            ),
                            lineWidth: 3
                        )
                        .frame(width: 60 + CGFloat(index * 15))
                        .rotationEffect(.degrees(rotation + Double(index * 120)))
                        .opacity(0.8 - Double(index) * 0.2)
                }
            }
            .onAppear {
                withAnimation(.linear(duration: 2.0).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
            
            Text("Loading levels...")
                .font(.system(size: 18, weight: .medium, design: .rounded))
                .foregroundColor(SpectrumColors.textOnColor)
        }
        .padding(SpectrumLayout.Spacing.xl)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

struct ModernLoadingOverlay: View {
    @State private var rotation: Double = 0
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            ModernLoadingView()
        }
    }
}

struct ModernEmptyStateView: View {
    let onRetry: () -> Void
    
    var body: some View {
        VStack(spacing: SpectrumLayout.Spacing.lg) {
            // Error icon with glow
            ZStack {
                Circle()
                    .fill(SpectrumColors.brandRed.opacity(0.2))
                    .frame(width: 80, height: 80)
                    .blur(radius: 8)
                
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundColor(SpectrumColors.brandRed)
            }
            
            VStack(spacing: SpectrumLayout.Spacing.sm) {
                Text("No Levels Found")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(SpectrumColors.brandRed)
                
                Text("Check that level files are included in the bundle")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(SpectrumColors.strokeLight)
                    .multilineTextAlignment(.center)
            }
            
            ModernButton(
                title: "🔄 Retry",
                style: .secondary,
                action: onRetry
            )
            .frame(maxWidth: 200)
        }
        .padding(SpectrumLayout.Spacing.xl)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
        .padding(SpectrumLayout.Spacing.lg)
    }
}

// MARK: - Modern World Tabs

struct ModernWorldTabsView: View {
    let worlds: [WorldItem]
    @Binding var selectedWorld: Int
    let onWorldSelected: (Int) -> Void
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: SpectrumLayout.Spacing.md) {
                ForEach(Array(worlds.enumerated()), id: \.offset) { index, world in
                    ModernWorldTabButton(
                        world: world,
                        isSelected: selectedWorld == index,
                        onTap: {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                            onWorldSelected(index)
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, SpectrumLayout.Spacing.lg)
        }
    }
}

struct ModernWorldTabButton: View {
    let world: WorldItem
    let isSelected: Bool
    let onTap: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: SpectrumLayout.Spacing.sm) {
                // World icon
                ZStack {
                    Circle()
                        .fill(iconBackgroundGradient)
                        .frame(width: 50, height: 50)
                        .overlay(
                            Circle()
                                .stroke(borderGradient, lineWidth: 2)
                        )
                    
                    Text("\(world.name.prefix(1))")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                
                // World name
                Text(world.name)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(textColor)
                
                // Enhanced progress bar
                ZStack {
                    Capsule()
                        .fill(SpectrumColors.strokeLight.opacity(0.3))
                        .frame(width: 70, height: 6)
                    
                    Capsule()
                        .fill(progressGradient)
                        .frame(width: 70 * (Double(world.completion) / Double(world.totalLevels)), height: 6)
                        .animation(.easeInOut(duration: 0.5), value: world.completion)
                }
            }
            .padding(.horizontal, SpectrumLayout.Spacing.md)
            .padding(.vertical, SpectrumLayout.Spacing.sm)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(backgroundGradient)
                    .shadow(
                        color: shadowColor,
                        radius: isSelected ? 12 : 6,
                        x: 0,
                        y: isSelected ? 6 : 3
                    )
            )
            .scaleEffect(isPressed ? 0.95 : (isSelected ? 1.05 : 1.0))
            .opacity(world.isUnlocked ? 1.0 : 0.6)
        }
        .disabled(!world.isUnlocked)
        .buttonStyle(PlainButtonStyle())
        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = pressing
            }
        }, perform: {})
    }
    
    private var backgroundGradient: LinearGradient {
        if isSelected {
            return LinearGradient(
                colors: [
                    SpectrumColors.brandRed.opacity(0.3),
                    SpectrumColors.brandRed.opacity(0.1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.15),
                    Color.white.opacity(0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var iconBackgroundGradient: LinearGradient {
        if isSelected {
            return LinearGradient(
                colors: [
                    Color(red: 0.7, green: 0.8, blue: 0.9), // Нежно-голубой
                    Color(red: 0.7, green: 0.8, blue: 0.9).opacity(0.8)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [SpectrumColors.bgSecondary, SpectrumColors.bgPrimary],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var borderGradient: LinearGradient {
        if isSelected {
            return LinearGradient(
                colors: [SpectrumColors.accentYellow.opacity(0.8), SpectrumColors.accentYellow.opacity(0.4)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [SpectrumColors.strokeLight.opacity(0.4), Color.clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var progressGradient: LinearGradient {
        LinearGradient(
            colors: [SpectrumColors.accentYellow, SpectrumColors.accentYellow.opacity(0.7)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    private var textColor: Color {
        isSelected ? SpectrumColors.textOnColor : SpectrumColors.strokeLight
    }
    
    private var shadowColor: Color {
        isSelected ? Color(red: 0.7, green: 0.8, blue: 0.9).opacity(0.4) : Color.black.opacity(0.2)
    }
}

// MARK: - Modern World Progress

struct ModernWorldProgressView: View {
    let world: WorldItem
    
    var body: some View {
        HStack(spacing: SpectrumLayout.Spacing.lg) {
            // Progress info
            VStack(alignment: .leading, spacing: SpectrumLayout.Spacing.xs) {
                HStack(spacing: 8) {
                    Text("Progress")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(SpectrumColors.textOnColor)
                    
                    Text("\(world.completion)/\(world.totalLevels)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(SpectrumColors.accentYellow)
                }
                
                let goldCount = world.levels.filter { $0.rank == .gold }.count
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(SpectrumColors.accentYellow)
                    
                Text("Gold: \(goldCount)")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(SpectrumColors.accentYellow)
                }
            }
            
            Spacer()
            
            // Animated circular progress
            ZStack {
                // Background ring
                Circle()
                    .stroke(
                        SpectrumColors.strokeLight.opacity(0.3),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .frame(width: 60, height: 60)
                
                // Progress ring
                Circle()
                    .trim(from: 0, to: Double(world.completion) / Double(world.totalLevels))
                    .stroke(
                        AngularGradient(
                            colors: [
                                Color(red: 0.7, green: 0.8, blue: 0.9), // Нежно-голубой
                                Color(red: 0.8, green: 0.9, blue: 0.8), // Мягкий мятный
                                Color(red: 0.8, green: 0.7, blue: 0.9)  // Мягкий лавандовый
                            ],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .frame(width: 60, height: 60)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1.0), value: world.completion)
                
                // Center percentage
                Text("\(Int(Double(world.completion) / Double(world.totalLevels) * 100))%")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(SpectrumColors.textOnColor)
            }
            .shadow(
                color: SpectrumColors.brandRed.opacity(0.3),
                radius: 8,
                x: 0,
                y: 4
            )
        }
        .padding(SpectrumLayout.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.15),
                            Color.white.opacity(0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    SpectrumColors.strokeLight.opacity(0.3),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
        .shadow(
            color: Color.black.opacity(0.1),
            radius: 8,
            x: 0,
            y: 4
        )
    }
}

// MARK: - Modern Level Grid

struct ModernLevelGridView: View {
    let levels: [LevelItem]
    let isWorldUnlocked: Bool
    let onLevelTapped: (String) -> Void
    
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 20), count: 5)
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 28) {
                ForEach(Array(levels.enumerated()), id: \.offset) { index, level in
                    ModernLevelButtonView(
                        level: level,
                        isWorldUnlocked: isWorldUnlocked,
                        animationDelay: Double(index) * 0.05,
                        onTap: {
                            if level.isUnlocked {
                                onLevelTapped(level.id)
                            }
                        }
                    )
                }
            }
            .padding(SpectrumLayout.Spacing.lg)
        }
    }
}

// MARK: - Modern Level Button
    
struct ModernLevelButtonView: View {
    let level: LevelItem
    let isWorldUnlocked: Bool
    let animationDelay: Double
    let onTap: () -> Void
    
    @State private var isPressed = false
    @State private var scale: CGFloat = 0.8
    @State private var opacity: Double = 0
    @State private var glowIntensity: Double = 0
    
    var body: some View {
        Button(action: onTap) {
            ZStack {
                // Glow effect for special levels
                if level.rank == .gold {
                    Circle()
                        .fill(SpectrumColors.accentYellow.opacity(0.3))
                        .frame(width: 80, height: 80)
                        .blur(radius: 8)
                        .scaleEffect(1.0 + glowIntensity * 0.2)
                        .opacity(glowIntensity)
                }
                
                // Main button background
                Circle()
                    .fill(backgroundGradient)
                    .frame(width: 64, height: 64)
                    .overlay(
                        Circle()
                            .stroke(borderGradient, lineWidth: 2.5)
                    )
                    .shadow(
                        color: shadowColor,
                        radius: isPressed ? 4 : 8,
                        x: 0,
                        y: isPressed ? 2 : 4
                    )
                
                // Content
                VStack(spacing: 2) {
                    // Level number
                    Text("\(level.number)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(textColor)
                    
                    // Rank stars
                    if level.rank != .none {
                        ModernRankIndicatorView(rank: level.rank)
                    }
                }
                
                // Gold crown overlay
                if level.rank == .gold {
                    VStack {
                        Spacer()
                        Image(systemName: "crown.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(SpectrumColors.accentYellow)
                            .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                            .offset(y: -64)
                    }
                }
                
                // Lock overlay with enhanced styling
                if !level.isUnlocked || !isWorldUnlocked {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.black.opacity(0.7),
                                    Color.black.opacity(0.5)
                                ],
                                center: .center,
                                startRadius: 10,
                                endRadius: 32
                            )
                        )
                        .frame(width: 64, height: 64)
                    
                    Image(systemName: "lock.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(SpectrumColors.strokeLight)
                }
            }
        }
        .disabled(!level.isUnlocked || !isWorldUnlocked)
        .scaleEffect(isPressed ? 0.9 : scale)
        .opacity(opacity)
        .buttonStyle(PlainButtonStyle())
        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.15)) {
                isPressed = pressing
            }
        }, perform: {})
        .onAppear {
            // Staggered entrance animation
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(animationDelay)) {
                scale = 1.0
                opacity = 1.0
            }
            
            // Gold level glow animation
            if level.rank == .gold {
                DispatchQueue.main.asyncAfter(deadline: .now() + animationDelay + 0.5) {
                    withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                        glowIntensity = 1.0
                    }
                }
            }
        }
    }
    
    private var backgroundGradient: LinearGradient {
        switch level.rank {
        case .none:
            if level.isUnlocked {
                return LinearGradient(
                    colors: [
                        Color.white.opacity(0.2),
                        Color.white.opacity(0.1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                return LinearGradient(
                    colors: [
                        SpectrumColors.strokeLight.opacity(0.1),
                        SpectrumColors.strokeLight.opacity(0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        case .bronze, .silver:
            return LinearGradient(
                colors: [
                    Color(red: 0.8, green: 0.9, blue: 0.8).opacity(0.8), // Мягкий мятный
                    Color(red: 0.8, green: 0.9, blue: 0.8).opacity(0.6)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .gold:
            return LinearGradient(
                colors: [
                    SpectrumColors.accentYellow.opacity(0.3),
                    SpectrumColors.accentYellow.opacity(0.1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var borderGradient: LinearGradient {
        switch level.rank {
        case .none:
            return LinearGradient(
                colors: [
                    level.isUnlocked ? SpectrumColors.strokeLight.opacity(0.5) : SpectrumColors.strokeLight.opacity(0.2),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .bronze, .silver:
            return LinearGradient(
                colors: [
                    Color(red: 0.9, green: 0.9, blue: 0.7), // Мягкий золотистый
                    Color(red: 0.9, green: 0.9, blue: 0.7).opacity(0.6)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .gold:
            return LinearGradient(
                colors: [SpectrumColors.accentYellow, SpectrumColors.accentYellow.opacity(0.6)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var textColor: Color {
        switch level.rank {
        case .none:
            return level.isUnlocked ? SpectrumColors.textOnColor : SpectrumColors.strokeLight.opacity(0.6)
        case .bronze, .silver, .gold:
            return SpectrumColors.textOnColor
        }
    }
    
    private var shadowColor: Color {
        switch level.rank {
        case .none:
            return Color.black.opacity(0.2)
        case .bronze, .silver:
            return SpectrumColors.brandRed.opacity(0.4)
        case .gold:
            return SpectrumColors.accentYellow.opacity(0.4)
        }
    }
}

// MARK: - Modern Rank Indicator

struct ModernRankIndicatorView: View {
    let rank: RankType
    
    var body: some View {
        HStack(spacing: 1) {
            ForEach(0..<maxStars, id: \.self) { index in
                Image(systemName: index < filledStars ? "star.fill" : "star")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(starColor)
                    .shadow(color: .black.opacity(0.3), radius: 1, x: 0, y: 0.5)
            }
        }
    }
    
    private var maxStars: Int { 3 }
    
    private var filledStars: Int {
        switch rank {
        case .none: return 0
        case .bronze: return 1
        case .silver: return 2
        case .gold: return 3
        }
    }
    
    private var starColor: Color {
        switch rank {
        case .none: return SpectrumColors.strokeLight.opacity(0.3)
        case .bronze: return SpectrumColors.textOnColor.opacity(0.8)
        case .silver: return SpectrumColors.textOnColor
        case .gold: return SpectrumColors.accentYellow
        }
    }
}

// MARK: - Modern Back Button

struct ModernBackButton: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isPressed = false
    
    var body: some View {
        Button(action: { dismiss() }) {
            HStack(spacing: 8) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                Text("Back")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(red: 0.7, green: 0.8, blue: 0.9), // Нежно-голубой
                        Color(red: 0.8, green: 0.7, blue: 0.9)  // Мягкий лавандовый
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(
                                colors: [
                                Color.white.opacity(0.2),
                                Color.white.opacity(0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                        RoundedRectangle(cornerRadius: 16)
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            SpectrumColors.brandRed.opacity(0.6),
                                        SpectrumColors.accentYellow.opacity(0.4)
                                        ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                    ),
                                lineWidth: 2
                                )
                        )
            )
            .shadow(
                color: SpectrumColors.brandRed.opacity(0.3),
                radius: isPressed ? 4 : 8,
                x: 0,
                y: isPressed ? 2 : 4
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = pressing
            }
        }, perform: {})
    }
}

// MARK: - Preview

struct PrismLevelSelectView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            PrismLevelSelectView(
                viewModel: DependencyContainer.shared.levelSelectViewModel
            )
        }
    }
}

