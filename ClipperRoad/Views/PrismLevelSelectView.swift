import SwiftUI

struct PrismLevelSelectView: View {
    
    @StateObject private var viewModel: LevelSelectViewModel
    @State private var showGame = false
    @State private var selectedLevelId: String?
    
    init(viewModel: LevelSelectViewModel) {
        self._viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        ZStack {
            SpectrumColors.backgroundGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                if viewModel.isLoading {
                    Spacer()
                    Text("Loading levels...")
                        .font(SpectrumTypography.bodyStyle)
                        .foregroundColor(SpectrumColors.textOnColor)
                    Spacer()
                } else if viewModel.worlds.isEmpty {
                    Spacer()
                    VStack(spacing: SpectrumLayout.Spacing.md) {
                        Text("No levels found")
                            .font(SpectrumTypography.subtitleStyle)
                            .foregroundColor(SpectrumColors.brandRed)
                        
                        Text("Check that level files are included in the bundle")
                            .font(SpectrumTypography.bodyStyle)
                            .foregroundColor(SpectrumColors.strokeLight)
                            .multilineTextAlignment(.center)
                        
                        Button("Retry") {
                            viewModel.load()
                        }
                        .spectrumButton()
                        .frame(width: 120)
                    }
                    .padding(SpectrumLayout.Spacing.lg)
                    Spacer()
                } else {
                    // World selection tabs
                    WorldTabsView(
                        worlds: viewModel.worlds,
                        selectedWorld: $viewModel.selectedWorld,
                        onWorldSelected: viewModel.selectWorld
                    )
                    .padding(.top, SpectrumLayout.Spacing.md)
                    
                    // Current world progress
                    if viewModel.selectedWorld < viewModel.worlds.count {
                        let currentWorld = viewModel.worlds[viewModel.selectedWorld]
                        WorldProgressView(world: currentWorld)
                            .padding(.horizontal, SpectrumLayout.Spacing.lg)
                            .padding(.vertical, SpectrumLayout.Spacing.md)
                    }
                    
                    // Level grid
                    if viewModel.selectedWorld < viewModel.worlds.count {
                        let currentWorld = viewModel.worlds[viewModel.selectedWorld]
                        LevelGridView(
                            levels: currentWorld.levels,
                            isWorldUnlocked: currentWorld.isUnlocked,
                            onLevelTapped: { levelId in
                                selectedLevelId = levelId
                                showGame = true
                            }
                        )
                    } else {
                        Spacer()
                    }
                }
            }
            
            if viewModel.isLoading {
                LoadingOverlayView()
            }
        }
        .navigationTitle("Select Level")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                CustomBackButton()
            }
        }
        .navigationDestination(isPresented: $showGame) {
            if let levelId = selectedLevelId {
                PrismGameView(
                    viewModel: DependencyContainer.shared.gameViewModel,
                    levelId: levelId
                )
            }
        }
        .onAppear {
            print("PrismLevelSelectView appeared")
            print("Current worlds count: \(viewModel.worlds.count)")
            print("Is loading: \(viewModel.isLoading)")
            viewModel.load()
        }
        .onChange(of: showGame) { newValue in
            // Reload levels when returning from game
            if !newValue {
                print("Returned from game, reloading levels...")
                viewModel.load()
            }
        }
    }
}

// MARK: - World Tabs

struct WorldTabsView: View {
    
    let worlds: [WorldItem]
    @Binding var selectedWorld: Int
    let onWorldSelected: (Int) -> Void
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: SpectrumLayout.Spacing.md) {
                ForEach(Array(worlds.enumerated()), id: \.offset) { index, world in
                    WorldTabButton(
                        world: world,
                        isSelected: selectedWorld == index,
                        onTap: {
                            onWorldSelected(index)
                        }
                    )
                }
            }
            .padding(.horizontal, SpectrumLayout.Spacing.lg)
        }
    }
}

struct WorldTabButton: View {
    
    let world: WorldItem
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: SpectrumLayout.Spacing.xs) {
                Text(world.name)
                    .font(SpectrumTypography.buttonStyle)
                    .foregroundColor(textColor)
                
                // Progress indicator
                ProgressView(value: Double(world.completion), total: Double(world.totalLevels))
                    .progressViewStyle(LinearProgressViewStyle(tint: SpectrumColors.accentYellow))
                    .frame(width: 80, height: 4)
            }
            .padding(.horizontal, SpectrumLayout.Spacing.md)
            .padding(.vertical, SpectrumLayout.Spacing.sm)
            .background(backgroundColor)
            .clipShape(Capsule())
            .opacity(world.isUnlocked ? 1.0 : 0.5)
        }
        .disabled(!world.isUnlocked)
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(SpectrumAnimation.easeOut, value: isSelected)
    }
    
    private var backgroundColor: Color {
        if isSelected {
            return SpectrumColors.brandRed
        } else {
            return SpectrumColors.hudSurface
        }
    }
    
    private var textColor: Color {
        if isSelected {
            return SpectrumColors.textOnColor
        } else {
            return SpectrumColors.strokeLight
        }
    }
}

// MARK: - World Progress

struct WorldProgressView: View {
    
    let world: WorldItem
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: SpectrumLayout.Spacing.xs) {
                Text("Progress: \(world.completion)/\(world.totalLevels)")
                    .font(SpectrumTypography.bodyStyle)
                    .foregroundColor(SpectrumColors.textOnColor)
                
                let goldCount = world.levels.filter { $0.rank == .gold }.count
                Text("Gold: \(goldCount)")
                    .font(SpectrumTypography.captionStyle)
                    .foregroundColor(SpectrumColors.accentYellow)
            }
            
            Spacer()
            
            // World completion percentage
            ZStack {
                Circle()
                    .stroke(SpectrumColors.strokeLight.opacity(0.3), lineWidth: 4)
                    .frame(width: 50, height: 50)
                
                Circle()
                    .trim(from: 0, to: Double(world.completion) / Double(world.totalLevels))
                    .stroke(SpectrumColors.brandRed, lineWidth: 4)
                    .frame(width: 50, height: 50)
                    .rotationEffect(.degrees(-90))
                
                Text("\(Int(Double(world.completion) / Double(world.totalLevels) * 100))%")
                    .font(SpectrumTypography.captionStyle)
                    .foregroundColor(SpectrumColors.textOnColor)
            }
        }
        .padding(SpectrumLayout.Spacing.md)
        .spectrumHUD()
    }
}

// MARK: - Level Grid

struct LevelGridView: View {
    
    let levels: [LevelItem]
    let isWorldUnlocked: Bool
    let onLevelTapped: (String) -> Void
    
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 24), count: 5)
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 36) {
                ForEach(levels) { level in
                    LevelButtonView(
                        level: level,
                        isWorldUnlocked: isWorldUnlocked,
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

// MARK: - Level Button

struct LevelButtonView: View {
    
    let level: LevelItem
    let isWorldUnlocked: Bool
    let onTap: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: onTap) {
            ZStack {
                // Background circle
                Circle()
                    .fill(backgroundColor)
                    .frame(width: SpectrumLayout.levelButtonSize, height: SpectrumLayout.levelButtonSize)
                    .overlay(
                        Circle()
                            .stroke(borderColor, lineWidth: 2)
                    )
                
                // Content
                VStack(spacing: 2) {
                    // Level number
                    Text("\(level.number)")
                        .font(SpectrumTypography.buttonStyle)
                        .foregroundColor(textColor)
                    
                    // Rank indicator
                    if level.rank != .none {
                        RankIndicatorView(rank: level.rank)
                    }
                }
                
                // Gold crown overlay
                if level.rank == .gold {
                    VStack {
                        Image(systemName: "crown.fill")
                            .font(.caption)
                            .foregroundColor(SpectrumColors.accentYellow)
                            .offset(y: -25)
                        Spacer()
                    }
                }
                
                // Lock overlay
                if !level.isUnlocked || !isWorldUnlocked {
                    Circle()
                        .fill(Color.black.opacity(0.6))
                        .frame(width: SpectrumLayout.levelButtonSize, height: SpectrumLayout.levelButtonSize)
                    
                    Image(systemName: "lock.fill")
                        .font(.title3)
                        .foregroundColor(SpectrumColors.strokeLight)
                }
            }
        }
        .disabled(!level.isUnlocked || !isWorldUnlocked)
        .scaleEffect(isPressed ? 0.95 : 1.0)
        .animation(SpectrumAnimation.easeOut, value: isPressed)
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.easeInOut(duration: 0.1)) {
                    isPressed = false
                }
            }
            onTap()
        }
    }
    
    private var backgroundColor: Color {
        switch level.rank {
        case .none:
            return level.isUnlocked ? SpectrumColors.hudSurface : SpectrumColors.LevelStatus.locked
        case .bronze, .silver:
            return SpectrumColors.brandRed.opacity(0.8)
        case .gold:
            return SpectrumColors.accentYellow.opacity(0.2)
        }
    }
    
    private var borderColor: Color {
        switch level.rank {
        case .none:
            return level.isUnlocked ? SpectrumColors.strokeLight : SpectrumColors.strokeLight.opacity(0.3)
        case .bronze, .silver:
            return SpectrumColors.brandRed
        case .gold:
            return SpectrumColors.accentYellow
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
}

// MARK: - Rank Indicator

struct RankIndicatorView: View {
    
    let rank: RankType
    
    var body: some View {
        HStack(spacing: 1) {
            ForEach(0..<maxStars, id: \.self) { index in
                Image(systemName: index < filledStars ? "star.fill" : "star")
                    .font(.caption2)
                    .foregroundColor(starColor)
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

// MARK: - Custom Back Button

struct CustomBackButton: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        Button(action: { dismiss() }) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                Text("Back")
                    .font(.system(size: 17, weight: .medium))
            }
            .foregroundStyle(
                LinearGradient(
                    colors: [SpectrumColors.brandRed, SpectrumColors.brandRed.opacity(0.8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                ZStack {
                    // Glow effect
                    RoundedRectangle(cornerRadius: 12)
                        .fill(SpectrumColors.brandRed.opacity(0.2))
                        .blur(radius: 8)
                    
                    // Main background
                    RoundedRectangle(cornerRadius: 12)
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
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            SpectrumColors.brandRed.opacity(0.6),
                                            SpectrumColors.brandRed.opacity(0.3)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 1.5
                                )
                        )
                }
            )
            .shadow(
                color: SpectrumColors.brandRed.opacity(0.3),
                radius: 8,
                x: 0,
                y: 2
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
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
