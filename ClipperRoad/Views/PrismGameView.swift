import SwiftUI

struct PrismGameView: View {
    
    @StateObject private var viewModel: GameViewModel
    @State private var showPauseMenu = false
    @State private var showWinScreen = false
    @Environment(\.dismiss) private var dismiss
    
    let levelId: String
    let onMainMenu: (() -> Void)?
    
    init(viewModel: GameViewModel, levelId: String, onMainMenu: (() -> Void)? = nil) {
        self._viewModel = StateObject(wrappedValue: viewModel)
        self.levelId = levelId
        self.onMainMenu = onMainMenu
    }
    
    var body: some View {
        ZStack {
            // Background gradient
            SpectrumColors.backgroundGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // HUD
                GameHUDView(
                    moves: viewModel.moves,
                    timeMs: viewModel.timeMs,
                    deaths: viewModel.deaths
                )
                .padding(.horizontal, SpectrumLayout.Spacing.lg)
                .padding(.top, SpectrumLayout.Spacing.sm)
                
                // Game area
                Spacer()
                
            GameAreaView(
                onGravityChange: { direction in
                    viewModel.onGravityChange(direction: direction)
                },
                viewModel: viewModel
            )
                .aspectRatio(12.0/20.0, contentMode: .fit) // Match level grid ratio
                .padding(.horizontal, SpectrumLayout.Spacing.md)
                
                Spacer()
                
                // Control buttons
                GameControlsView(
                    onPause: {
                        viewModel.togglePause()
                        showPauseMenu = viewModel.paused
                    },
                    onRestart: viewModel.restart
                )
                .padding(.horizontal, SpectrumLayout.Spacing.lg)
                .padding(.bottom, SpectrumLayout.bottomSafeOffset)
            }
            
            // Pause overlay
            if viewModel.paused && showPauseMenu {
                PauseMenuView(
                    onResume: {
                        viewModel.togglePause()
                        showPauseMenu = false
                    },
                    onRestart: {
                        viewModel.restart()
                        showPauseMenu = false
                    },
                    onMainMenu: {
                        if let onMainMenu = onMainMenu {
                            onMainMenu()
                        } else {
                            dismiss()
                        }
                    }
                )
            }
            
            // Win screen
            if viewModel.showWinScreen, let result = viewModel.winResult {
                WinScreenView(
                    result: result,
                    moves: viewModel.moves,
                    timeMs: viewModel.timeMs,
                    deaths: viewModel.deaths,
                    onNext: {
                        if let nextLevel = result.nextLevelId {
                            viewModel.startLevel(levelId: nextLevel)
                        } else {
                            dismiss()
                        }
                    },
                    onReplay: {
                        viewModel.restart()
                    },
                    onMainMenu: {
                        if let onMainMenu = onMainMenu {
                            onMainMenu()
                        } else {
                            dismiss()
                        }
                    }
                )
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.startLevel(levelId: levelId)
        }
    }
}

// MARK: - Game HUD

struct GameHUDView: View {
    
    let moves: Int
    let timeMs: Int
    let deaths: Int
    
    var body: some View {
        HStack {
            // Moves
            HUDStatView(
                title: "Moves",
                value: "\(moves)",
                color: SpectrumColors.brandRed
            )
            
            Spacer()
            
            // Timer
            HUDStatView(
                title: "Time",
                value: formatTime(timeMs),
                color: SpectrumColors.brandRed
            )
            
            Spacer()
            
            // Deaths
            HUDStatView(
                title: "Deaths",
                value: "\(deaths)",
                color: SpectrumColors.brandRed
            )
        }
        .padding(.vertical, SpectrumLayout.Spacing.sm)
        .padding(.horizontal, SpectrumLayout.Spacing.md)
        .spectrumHUD()
    }
    
    private func formatTime(_ ms: Int) -> String {
        let seconds = ms / 1000
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        let remainingMs = (ms % 1000) / 100
        
        return String(format: "%d:%02d.%d", minutes, remainingSeconds, remainingMs)
    }
}

struct HUDStatView: View {
    
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 2) {
            Text(title)
                .font(SpectrumTypography.captionStyle)
                .foregroundColor(SpectrumColors.strokeLight)
            
            Text(value)
                .font(SpectrumTypography.hudStyle)
                .foregroundColor(color)
        }
    }
}

// MARK: - Game Area

struct GameAreaView: View {
    
    let onGravityChange: (GravityDirection) -> Void
    let viewModel: GameViewModel
    @State private var showZoneIndicators = false
    
    var body: some View {
        ZStack {
            // Game field background
            RoundedRectangle(cornerRadius: SpectrumLayout.CornerRadius.medium)
                .fill(Color.black.opacity(0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: SpectrumLayout.CornerRadius.medium)
                        .stroke(SpectrumColors.strokeLight.opacity(0.3), lineWidth: 2)
                )
            
            // Game scene with real physics
            RealGameSceneView(viewModel: viewModel)
            
            // Zone indicators (if enabled)
            if showZoneIndicators {
                ZoneIndicatorsView()
            }
            
            // Touch zones - MUST BE LAST to be on top
            TouchZonesView(onGravityChange: onGravityChange)
        }
        .onAppear {
            loadSettings()
        }
    }
    
    private func loadSettings() {
        do {
            let settings = try DependencyContainer.shared.settingsRepository.loadSettings()
            showZoneIndicators = settings.zoneArrowsEnabled
        } catch {
            // Failed to load settings, using defaults
        }
    }
}

// MARK: - Zone Indicators

struct ZoneIndicatorsView: View {
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            
            ZStack {
                // Top zone
                VStack {
                    Image(systemName: "arrow.up")
                        .font(.title2)
                        .foregroundColor(SpectrumColors.strokeLight.opacity(0.3))
                        .padding(.top, 20)
                    Spacer()
                }
                
                // Bottom zone
                VStack {
                    Spacer()
                    Image(systemName: "arrow.down")
                        .font(.title2)
                        .foregroundColor(SpectrumColors.strokeLight.opacity(0.3))
                        .padding(.bottom, 20)
                }
                
                // Left zone
                HStack {
                    Image(systemName: "arrow.left")
                        .font(.title2)
                        .foregroundColor(SpectrumColors.strokeLight.opacity(0.3))
                        .padding(.leading, 20)
                    Spacer()
                }
                
                // Right zone
                HStack {
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.title2)
                        .foregroundColor(SpectrumColors.strokeLight.opacity(0.3))
                        .padding(.trailing, 20)
                }
            }
        }
    }
}

// MARK: - Touch Zones

struct TouchZonesView: View {
    
    let onGravityChange: (GravityDirection) -> Void
    
    var body: some View {
        // Correct 4-zone approach according to TZ
        VStack(spacing: 0) {
            // Top zone = UP
            Rectangle()
                .fill(Color.clear)
                .contentShape(Rectangle())
                .onTapGesture {
                    onGravityChange(.up)
                }
            
            // Middle section with LEFT and RIGHT
            HStack(spacing: 0) {
                // Left zone = LEFT
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        onGravityChange(.left)
                    }
                
                // Right zone = RIGHT
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        onGravityChange(.right)
                    }
            }
            
            // Bottom zone = DOWN
            Rectangle()
                .fill(Color.clear)
                .contentShape(Rectangle())
                .onTapGesture {
                    onGravityChange(.down)
                }
        }
    }
}

// MARK: - Game Scene Placeholder

struct GameScenePlaceholderView: View {
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Sample platforms
                RoundedRectangle(cornerRadius: 4)
                    .fill(SpectrumColors.platformLight)
                    .frame(width: 120, height: 16)
                    .position(x: geometry.size.width * 0.3, y: geometry.size.height * 0.4)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(SpectrumColors.platformMedium)
                    .frame(width: 80, height: 16)
                    .position(x: geometry.size.width * 0.7, y: geometry.size.height * 0.6)
                
                // Sample spike
                Triangle()
                    .fill(SpectrumColors.brandRed)
                    .frame(width: 20, height: 20)
                    .position(x: geometry.size.width * 0.5, y: geometry.size.height * 0.8)
                
                // Sample portal
                Circle()
                    .stroke(SpectrumColors.accentYellow, lineWidth: 4)
                    .frame(width: 30, height: 30)
                    .position(x: geometry.size.width * 0.2, y: geometry.size.height * 0.7)
                
                // Sample finish
                Capsule()
                    .stroke(SpectrumColors.accentYellow, lineWidth: 3)
                    .frame(width: 40, height: 20)
                    .position(x: geometry.size.width * 0.8, y: geometry.size.height * 0.9)
                
                // Ball - static for now
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white, SpectrumColors.textOnColor.opacity(0.8)],
                            center: .topLeading,
                            startRadius: 2,
                            endRadius: 12
                        )
                    )
                    .frame(width: 24, height: 24)
                    .position(x: 144, y: 192)
                    .shadow(
                        color: SpectrumShadow.GameObjects.color,
                        radius: SpectrumShadow.GameObjects.radius,
                        x: SpectrumShadow.GameObjects.x,
                        y: SpectrumShadow.GameObjects.y
                    )
            }
        }
    }
}

// MARK: - Real Game Scene

struct RealGameSceneView: View {
    
    @ObservedObject var viewModel: GameViewModel
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Level objects from JSON
                LevelObjectsView(viewModel: viewModel, screenSize: geometry.size)
                
                // Physics-controlled ball
                PhysicsBallView(viewModel: viewModel, screenSize: geometry.size)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

// MARK: - Level Objects View

struct LevelObjectsView: View {
    
    @ObservedObject var viewModel: GameViewModel
    let screenSize: CGSize
    
    var body: some View {
        Group {
            if let level = viewModel.currentLevel {
                LevelContentView(level: level, screenSize: screenSize)
            } else {
                Text("Loading level...")
                    .foregroundColor(SpectrumColors.textOnColor)
            }
        }
    }
}

struct LevelContentView: View {
    let level: LevelDefinition
    let screenSize: CGSize
    @ObservedObject var ballController = DependencyContainer.shared.ballController
    
    var body: some View {
        let levelSize = CGSize(
            width: CGFloat(level.grid.width * level.grid.tile),
            height: CGFloat(level.grid.height * level.grid.tile)
        )
        let scale = min(screenSize.width / levelSize.width, screenSize.height / levelSize.height)
        
        return Canvas { context, size in
            // Apply scaling
            context.scaleBy(x: scale, y: scale)
            
            // Draw walls
            for wall in level.objects.walls {
                let rect = CGRect(
                    x: CGFloat(wall.x * level.grid.tile),
                    y: CGFloat(wall.y * level.grid.tile),
                    width: CGFloat(wall.w * level.grid.tile),
                    height: CGFloat(wall.h * level.grid.tile)
                )
                let path = RoundedRectangle(cornerRadius: 4).path(in: rect)
                context.fill(path, with: .color(SpectrumColors.platformLight))
            }
            
            // Draw spikes
            for spike in level.objects.spikes {
                let spikeSize: CGFloat = 24
                let spikeX = CGFloat(spike.x * level.grid.tile) + CGFloat(level.grid.tile - Int(spikeSize)) / 2
                let spikeY = CGFloat(spike.y * level.grid.tile) + CGFloat(level.grid.tile - Int(spikeSize)) / 2
                let spikeRect = CGRect(x: spikeX, y: spikeY, width: spikeSize, height: spikeSize)
                let spikePath = Triangle().path(in: spikeRect)
                context.fill(spikePath, with: .color(SpectrumColors.brandRed))
            }
            
            // Draw doors
            for door in level.objects.doors {
                let rect = CGRect(
                    x: CGFloat(door.x * level.grid.tile),
                    y: CGFloat(door.y * level.grid.tile),
                    width: CGFloat(door.w * level.grid.tile),
                    height: CGFloat(door.h * level.grid.tile)
                )
                let path = RoundedRectangle(cornerRadius: 4).path(in: rect)
                
                // Check if door is open
                let isOpen = ballController.collectedKeys.count >= door.requiredKeys
                
                if isOpen {
                    // Open door - fully transparent with green outline
                    context.stroke(path, with: .color(Color.green), lineWidth: 3)
                } else {
                    // Closed door - solid brown
                    context.fill(path, with: .color(Color.brown))
                    
                    // Draw lock symbol
                    let lockSize: CGFloat = 16
                    let lockRect = CGRect(
                        x: rect.midX - lockSize / 2,
                        y: rect.midY - lockSize / 2,
                        width: lockSize,
                        height: lockSize
                    )
                    let lockPath = Circle().path(in: lockRect)
                    context.fill(lockPath, with: .color(Color.yellow))
                    
                    // Draw keyhole
                    let keyholeRect = CGRect(
                        x: rect.midX - 2,
                        y: lockRect.midY + 2,
                        width: 4,
                        height: 6
                    )
                    let keyholePath = RoundedRectangle(cornerRadius: 1).path(in: keyholeRect)
                    context.fill(keyholePath, with: .color(Color.black))
                }
            }
            
            // Draw keys (only if not collected)
            for key in level.objects.keys {
                let keyId = "\(key.x)-\(key.y)"
                if !ballController.collectedKeys.contains(keyId) {
                    let keySize: CGFloat = 20
                    let keyX = CGFloat(key.x * level.grid.tile) + CGFloat(level.grid.tile - Int(keySize)) / 2
                    let keyY = CGFloat(key.y * level.grid.tile) + CGFloat(level.grid.tile - Int(keySize)) / 2
                    let keyRect = CGRect(x: keyX, y: keyY, width: keySize, height: keySize)
                    
                    // Draw key as a circle with a small rectangle
                    let circlePath = Circle().path(in: keyRect)
                    context.fill(circlePath, with: .color(Color.yellow))
                    
                    let handleRect = CGRect(x: keyRect.maxX - 4, y: keyRect.midY - 2, width: 6, height: 4)
                    let handlePath = RoundedRectangle(cornerRadius: 1).path(in: handleRect)
                    context.fill(handlePath, with: .color(Color.yellow))
                }
            }
            
            // Draw finish
            let finishSize: CGFloat = 40
            let finishRect = CGRect(
                x: CGFloat(level.finish.x * level.grid.tile) + (CGFloat(level.grid.tile) - finishSize) / 2,
                y: CGFloat(level.finish.y * level.grid.tile) + (CGFloat(level.grid.tile) - finishSize) / 2,
                width: finishSize,
                height: finishSize
            )
            let circlePath = Circle().path(in: finishRect)
            context.stroke(circlePath, with: .color(SpectrumColors.accentYellow), lineWidth: 4)
        }
        .frame(width: levelSize.width * scale, height: levelSize.height * scale)
    }
}

// MARK: - Physics Ball View

struct PhysicsBallView: View {
    
    @ObservedObject var viewModel: GameViewModel
    let screenSize: CGSize
    
    var body: some View {
        // Calculate scale
        let levelSize = CGSize(width: 576, height: 960) // 12*48, 20*48
        let scale = min(screenSize.width / levelSize.width, screenSize.height / levelSize.height)
        
        let ballPos = DependencyContainer.shared.ballController.ballPosition
        let ballRotation = DependencyContainer.shared.ballController.ballRotation
        let ballScale = DependencyContainer.shared.ballController.ballScale
        let scaledPos = CGPoint(x: ballPos.x * scale, y: ballPos.y * scale)
        
        return GeometryReader { geo in
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white, SpectrumColors.textOnColor.opacity(0.8)],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 12
                    )
                )
                .frame(width: 24 * scale, height: 24 * scale)
                .scaleEffect(ballScale) // Add scale animation
                .rotationEffect(.degrees(ballRotation)) // Add rotation animation
                .position(scaledPos)
                .shadow(
                    color: SpectrumShadow.GameObjects.color,
                    radius: SpectrumShadow.GameObjects.radius * scale,
                    x: SpectrumShadow.GameObjects.x * scale,
                    y: SpectrumShadow.GameObjects.y * scale
                )
                .animation(.easeOut(duration: 0.1), value: ballScale) // Smooth scale animation
                .animation(.linear(duration: 0.05), value: ballRotation) // Smooth rotation
        }
    }
}

// MARK: - Triangle Shape

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
        
        return path
    }
}

// MARK: - Game Controls

struct GameControlsView: View {
    
    let onPause: () -> Void
    let onRestart: () -> Void
    
    var body: some View {
        HStack {
            Spacer()
            
            // Restart button
            Button(action: onRestart) {
                Image(systemName: "arrow.clockwise")
                    .font(.title2)
                    .foregroundColor(SpectrumColors.textOnColor)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(SpectrumColors.hudSurface)
                    )
            }
            
            Spacer()
            
            // Pause button
            Button(action: onPause) {
                Image(systemName: "pause.fill")
                    .font(.title2)
                    .foregroundColor(SpectrumColors.textOnColor)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(SpectrumColors.hudSurface)
                    )
            }
            
            Spacer()
        }
    }
}

// MARK: - Pause Menu

struct PauseMenuView: View {
    
    let onResume: () -> Void
    let onRestart: () -> Void
    let onMainMenu: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            VStack(spacing: SpectrumLayout.Spacing.lg) {
                Text("Paused")
                    .font(SpectrumTypography.titleStyle)
                    .foregroundColor(SpectrumColors.textOnColor)
                
                VStack(spacing: SpectrumLayout.Spacing.md) {
                    Button("Resume") {
                        onResume()
                    }
                    .spectrumButton()
                    .frame(width: 200)
                    
                    Button("Restart") {
                        onRestart()
                    }
                    .spectrumButton(style: .secondary)
                    .frame(width: 200)
                    
                    Button("Main Menu") {
                        onMainMenu()
                    }
                    .spectrumButton(style: .secondary)
                    .frame(width: 200)
                }
            }
            .padding(SpectrumLayout.Spacing.xl)
            .spectrumHUD()
        }
    }
}

// MARK: - Win Screen

struct WinScreenView: View {
    
    let result: CompleteLevelResult
    let moves: Int
    let timeMs: Int
    let deaths: Int
    let onNext: () -> Void
    let onReplay: () -> Void
    let onMainMenu: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            VStack(spacing: SpectrumLayout.Spacing.lg) {
                // Celebration
                VStack(spacing: SpectrumLayout.Spacing.md) {
                    Text("Level Complete!")
                        .font(SpectrumTypography.titleStyle)
                        .foregroundColor(SpectrumColors.textOnColor)
                    
                    RankDisplayView(rank: result.achievedRank)
                    
                    if result.improved {
                        Text("New Best!")
                            .font(SpectrumTypography.buttonStyle)
                            .foregroundColor(SpectrumColors.accentYellow)
                    }
                }
                
                // Stats
                VStack(spacing: SpectrumLayout.Spacing.sm) {
                    HStack {
                        Text("Moves:")
                        Spacer()
                        Text("\(moves)")
                    }
                    .foregroundColor(SpectrumColors.textOnColor)
                    
                    HStack {
                        Text("Time:")
                        Spacer()
                        Text(formatTime(timeMs))
                    }
                    .foregroundColor(SpectrumColors.textOnColor)
                    
                    HStack {
                        Text("Deaths:")
                        Spacer()
                        Text("\(deaths)")
                    }
                    .foregroundColor(SpectrumColors.textOnColor)
                }
                .font(SpectrumTypography.bodyStyle)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: SpectrumLayout.CornerRadius.medium)
                        .fill(Color.black.opacity(0.2))
                )
                
                // Actions
                VStack(spacing: SpectrumLayout.Spacing.md) {
                    if result.nextLevelId != nil {
                        Button("Next Level") {
                            onNext()
                        }
                        .spectrumButton()
                        .frame(width: 200)
                    }
                    
                    Button("Replay") {
                        onReplay()
                    }
                    .spectrumButton(style: .secondary)
                    .frame(width: 200)
                    
                    Button("Level Select") {
                        onMainMenu()
                    }
                    .spectrumButton(style: .secondary)
                    .frame(width: 200)
                }
            }
            .padding(SpectrumLayout.Spacing.xl)
            .spectrumHUD()
        }
    }
    
    private func formatTime(_ ms: Int) -> String {
        let seconds = ms / 1000
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        let remainingMs = (ms % 1000) / 100
        
        return String(format: "%d:%02d.%d", minutes, remainingSeconds, remainingMs)
    }
}

// MARK: - Rank Display

struct RankDisplayView: View {
    
    let rank: RankType
    
    var body: some View {
        HStack(spacing: SpectrumLayout.Spacing.sm) {
            ForEach(0..<3, id: \.self) { index in
                Image(systemName: index < rank.rawValue ? "star.fill" : "star")
                    .font(.title)
                    .foregroundColor(starColor(for: index))
            }
        }
    }
    
    private func starColor(for index: Int) -> Color {
        if index < rank.rawValue {
            switch rank {
            case .bronze: return SpectrumColors.textOnColor.opacity(0.8)
            case .silver: return SpectrumColors.textOnColor
            case .gold: return SpectrumColors.accentYellow
            default: return SpectrumColors.strokeLight.opacity(0.3)
            }
        } else {
            return SpectrumColors.strokeLight.opacity(0.3)
        }
    }
}

// MARK: - Preview

struct PrismGameView_Previews: PreviewProvider {
    static var previews: some View {
        PrismGameView(
            viewModel: DependencyContainer.shared.gameViewModel,
            levelId: "W1-L01"
        )
    }
}
