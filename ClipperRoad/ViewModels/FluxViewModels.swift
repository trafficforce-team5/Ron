import Foundation
import Combine
import AudioToolbox
import UIKit

// MARK: - Main Menu ViewModel

class MainMenuViewModel: ObservableObject {
    
    @Published private(set) var lastLevelId: String = "W1-L01"
    @Published private(set) var isLoading = false
    
    private let loadProgress: LoadProgressUseCase
    
    init(loadProgress: LoadProgressUseCase) {
        self.loadProgress = loadProgress
    }
    
    func onAppear() {
        isLoading = true
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            do {
                let progress = try self?.loadProgress.execute()
                DispatchQueue.main.async {
                    self?.lastLevelId = progress?.lastLevelId ?? "W1-L01"
                    self?.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self?.isLoading = false
                }
            }
        }
    }
}

// MARK: - Level Select ViewModel

class LevelSelectViewModel: ObservableObject {
    
    @Published private(set) var worlds: [WorldItem] = []
    @Published var selectedWorld = 0
    @Published private(set) var isLoading = false
    
    private let progressRepo: ProgressRepository
    private let levelRepo: LevelDefinitionRepository
    
    init(progressRepo: ProgressRepository, levelRepo: LevelDefinitionRepository) {
        self.progressRepo = progressRepo
        self.levelRepo = levelRepo
    }
    
    func load() {
        print("LevelSelectViewModel.load() called")
        isLoading = true
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else {
                print("Self is nil in async block")
                return
            }
            
            do {
                print("Loading progress...")
                let progress = try self.progressRepo.loadProgress()
                print("Progress loaded: \(progress.lastLevelId)")
                
                print("Building world items...")
                let worlds = self.buildWorldItems(progress: progress)
                print("Built \(worlds.count) worlds")
                
                DispatchQueue.main.async { [weak self] in
                    self?.worlds = worlds
                    self?.isLoading = false
                    print("Worlds set, isLoading = false")
                }
            } catch {
                print("Error loading: \(error)")
                print("Error details: \(error.localizedDescription)")
                DispatchQueue.main.async { [weak self] in
                    self?.isLoading = false
                }
            }
        }
    }
    
    func selectWorld(_ index: Int) {
        guard index >= 0 && index < worlds.count else { return }
        selectedWorld = index
    }
    
    private func buildWorldItems(progress: PlayerProgressModel?) -> [WorldItem] {
        print("buildWorldItems called with progress: \(progress != nil)")
        var worldItems: [WorldItem] = []
        
        // Use default progress if none provided
        let safeProgress = progress ?? PlayerProgressModel.initial
        
        for worldNum in 1...4 {
            print("Building world \(worldNum)")
            let completion = getWorldCompletion(world: worldNum, progress: safeProgress)
            let isUnlocked = isWorldUnlocked(world: worldNum, progress: safeProgress)
            let levels = buildLevelItems(world: worldNum, progress: safeProgress)
            
            print("World \(worldNum): completion=\(completion), unlocked=\(isUnlocked), levels=\(levels.count)")
            
            let worldItem = WorldItem(
                id: worldNum,
                name: "World \(worldNum)",
                levels: levels,
                completion: completion,
                totalLevels: levels.count, // Use actual count instead of hardcoded 15
                isUnlocked: isUnlocked
            )
            
            worldItems.append(worldItem)
        }
        
        print("Built \(worldItems.count) world items")
        return worldItems
    }
    
    private func getWorldCompletion(world: Int, progress: PlayerProgressModel?) -> Int {
        guard let progress = progress else { return 0 }
        
        switch world {
        case 1: return progress.world1Completion
        case 2: return progress.world2Completion
        case 3: return progress.world3Completion
        case 4: return progress.world4Completion
        default: return 0
        }
    }
    
    private func isWorldUnlocked(world: Int, progress: PlayerProgressModel?) -> Bool {
        guard let progress = progress else { return world == 1 }
        
        switch world {
        case 1: return true
        case 2: return progress.world1Completion >= 1 // Just need to complete 1 level
        case 3: return progress.world2Completion >= 1
        case 4: return progress.world3Completion >= 1
        default: return false
        }
    }
    
    private func buildLevelItems(world: Int, progress: PlayerProgressModel?) -> [LevelItem] {
        print("buildLevelItems for world \(world)")
        var levelItems: [LevelItem] = []
        
        // First, try to load actual levels from bundle to see how many exist
        var actualLevelsCount = 0
        for levelNum in 1...15 {
            let levelId = "W\(world)-L\(String(format: "%02d", levelNum))"
            do {
                _ = try levelRepo.fetchLevel(id: levelId)
                actualLevelsCount += 1
            } catch {
                break // Stop when we can't find more levels
            }
        }
        
        // If no levels found, create at least 5 placeholder levels for testing
        let levelsToCreate = max(actualLevelsCount, world == 1 ? 5 : 1)
        
        for levelNum in 1...levelsToCreate {
            let levelId = "W\(world)-L\(String(format: "%02d", levelNum))"
            let isUnlocked = isLevelUnlocked(world: world, level: levelNum, progress: progress)
            
            // Try to get result
            var result: LevelResultModel?
            do {
                result = try progressRepo.fetchResult(levelId: levelId)
            } catch {
                result = nil
            }
            
            let levelItem = LevelItem(
                id: levelId,
                number: levelNum,
                isUnlocked: isUnlocked,
                rank: result?.rank ?? .none,
                bestMoves: result?.bestMoves,
                bestTime: result?.bestTimeMs
            )
            
            levelItems.append(levelItem)
        }
        
        print("Built \(levelItems.count) level items for world \(world)")
        return levelItems
    }
    
    private func isLevelUnlocked(world: Int, level: Int, progress: PlayerProgressModel?) -> Bool {
        if world == 1 && level == 1 { return true }
        
        // For world 1, levels unlock sequentially
        if world == 1 {
            let previousLevelId = "W1-L\(String(format: "%02d", level - 1))"
            do {
                let result = try progressRepo.fetchResult(levelId: previousLevelId)
                return result != nil
            } catch {
                return false
            }
        }
        
        // For other worlds, check if world is unlocked AND if it's the first level
        // Only the first level of each world should be unlocked when the world becomes available
        if isWorldUnlocked(world: world, progress: progress) {
            if level == 1 {
                return true // First level of unlocked world is always available
            } else {
                // Other levels unlock sequentially within the world
                let previousLevelId = "W\(world)-L\(String(format: "%02d", level - 1))"
                do {
                    let result = try progressRepo.fetchResult(levelId: previousLevelId)
                    return result != nil
                } catch {
                    return false
                }
            }
        }
        
        return false
    }
}

// MARK: - Game ViewModel

class GameViewModel: ObservableObject {
    
    @Published private(set) var moves: Int = 0
    @Published private(set) var timeMs: Int = 0
    @Published private(set) var deaths: Int = 0
    @Published private(set) var paused: Bool = false
    @Published private(set) var gameStarted: Bool = false
    @Published private(set) var showWinScreen: Bool = false
    @Published private(set) var winResult: CompleteLevelResult?
    @Published private(set) var currentLevel: LevelDefinition?
    
    private let startUC: StartLevelUseCase
    private let completeUC: CompleteLevelUseCase
    private var gameController: GameSceneControlling
    private let ballController: SimpleBallController
    private let settingsRepo: SettingsRepository
    
    private var gameTimer: Timer?
    private var currentLevelId: String = ""
    private var lastInputTime: Date = Date.distantPast
    
    init(
        startUC: StartLevelUseCase,
        completeUC: CompleteLevelUseCase,
        gameController: GameSceneControlling,
        ballController: SimpleBallController,
        settingsRepo: SettingsRepository
    ) {
        self.startUC = startUC
        self.completeUC = completeUC
        self.gameController = gameController
        self.ballController = ballController
        self.settingsRepo = settingsRepo
        
        setupGameCallbacks()
    }
    
    func startLevel(levelId: String) {
        print("GameViewModel.startLevel called with: \(levelId)")
        currentLevelId = levelId
        
        do {
            let context = try startUC.execute(levelId: levelId)
            print("Level context created, starting simple ball...")
            
            // Calculate start position from level definition
            let startPos = CGPoint(
                x: Double(context.definition.start.x * context.definition.grid.tile + context.definition.grid.tile/2),
                y: Double(context.definition.start.y * context.definition.grid.tile + context.definition.grid.tile/2)
            )
            
            // Set level for both controllers
            currentLevel = context.definition
            ballController.setLevel(context.definition)
            ballController.startLevel(startPosition: startPos)
            
            resetMetrics()
            showWinScreen = false
            winResult = nil
            
            // Start timer immediately
            startTimer()
            print("Level started successfully with simple ball physics")
            
        } catch {
            print("Failed to start level: \(error)")
        }
    }
    
    func onGravityChange(direction: GravityDirection) {
        print("GameViewModel.onGravityChange called with direction: \(direction)")
        
        // Check input debounce
        do {
            let settings = try settingsRepo.loadSettings()
            let debounceInterval = TimeInterval(settings.inputDebounceMs) / 1000.0
            let timeSinceLastInput = Date().timeIntervalSince(lastInputTime)
            
            if timeSinceLastInput < debounceInterval {
                print("Input debounced: \(timeSinceLastInput)s < \(debounceInterval)s")
                return
            }
            
            lastInputTime = Date()
        } catch {
            print("Failed to load settings: \(error)")
        }
        
        // Play tap sound and haptic
        SoundManager.shared.playSound(.tap)
        SoundManager.shared.playHaptic(.light)
        
        ballController.setGravity(direction: direction)
        
        // Count moves
        if !gameStarted {
            gameStarted = true
            moves = 1
        } else {
            moves += 1
        }
        print("Move count: \(moves)")
    }
    
    func togglePause() {
        paused.toggle()
        gameController.pause(paused)
        
        if paused {
            stopTimer()
        } else if gameStarted {
            startTimer()
        }
    }
    
    func restart() {
        print("GameViewModel.restart called")
        gameController.restart()
        
        // Restart ball controller
        if let level = currentLevel {
            let startPos = CGPoint(
                x: Double(level.start.x * level.grid.tile + level.grid.tile/2),
                y: Double(level.start.y * level.grid.tile + level.grid.tile/2)
            )
            ballController.setLevel(level)
            ballController.startLevel(startPosition: startPos)
        }
        
        resetMetrics()
        showWinScreen = false
        winResult = nil
        startTimer()
        print("Level restarted")
    }
    
    private func setupGameCallbacks() {
        gameController.onFirstMove = { [weak self] in
            DispatchQueue.main.async {
                self?.onFirstMove()
            }
        }
        
        gameController.onDeath = { [weak self] in
            DispatchQueue.main.async {
                self?.onDeath()
            }
        }
        
        ballController.onFinish = { [weak self] in
            DispatchQueue.main.async {
                print("BallController triggered finish callback")
                self?.onFinish()
            }
        }
        
        ballController.onDeath = { [weak self] in
            DispatchQueue.main.async {
                print("BallController triggered death callback")
                self?.onDeath()
            }
        }
        
        gameController.onFinish = { [weak self] in
            DispatchQueue.main.async {
                self?.onFinish()
            }
        }
    }
    
    private func onFirstMove() {
        print("onFirstMove called")
        if !gameStarted {
            gameStarted = true
            moves = 1
            // Timer already started in startLevel
            print("Game marked as started, moves = 1")
        } else {
            moves += 1
            print("Move incremented to: \(moves)")
        }
    }
    
    private func onDeath() {
        deaths += 1
        print("Death #\(deaths), restarting level...")
        restart()
    }
    
    private func onFinish() {
        stopTimer()
        
        let input = CompleteLevelInput(
            levelId: currentLevelId,
            moves: moves,
            timeMs: timeMs,
            deaths: deaths
        )
        
        do {
            let result = try completeUC.execute(input: input)
            winResult = result
            showWinScreen = true
        } catch {
            print("Failed to complete level: \(error)")
        }
    }
    
    private func startTimer() {
        gameTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.timeMs += 100
        }
    }
    
    private func stopTimer() {
        gameTimer?.invalidate()
        gameTimer = nil
    }
    
    private func resetMetrics() {
        moves = 0
        timeMs = 0
        deaths = 0
        gameStarted = false
        stopTimer()
    }
}

// MARK: - Settings ViewModel

class SettingsViewModel: ObservableObject {
    
    @Published var sfxVolume: Float = 0.7
    @Published var hapticsEnabled: Bool = true
    @Published var zoneArrowsEnabled: Bool = false
    @Published var inputDebounceMs: Int = 225
    
    private let updateUC: UpdateSettingsUseCase
    private let settingsRepo: SettingsRepository
    private let resetUC: ResetProgressUseCase
    
    init(
        updateUC: UpdateSettingsUseCase,
        settingsRepo: SettingsRepository,
        resetUC: ResetProgressUseCase
    ) {
        self.updateUC = updateUC
        self.settingsRepo = settingsRepo
        self.resetUC = resetUC
        
        loadSettings()
    }
    
    func loadSettings() {
        do {
            let settings = try settingsRepo.loadSettings()
            sfxVolume = settings.sfxVolume
            hapticsEnabled = settings.hapticsEnabled
            zoneArrowsEnabled = settings.zoneArrowsEnabled
            inputDebounceMs = settings.inputDebounceMs
        } catch {
            print("Failed to load settings: \(error)")
        }
    }
    
    func saveSfxVolume() {
        do {
            try updateUC.setSfxVolume(sfxVolume)
        } catch {
            print("Failed to save SFX volume: \(error)")
        }
    }
    
    func saveHapticsEnabled() {
        do {
            try updateUC.setHapticsEnabled(hapticsEnabled)
        } catch {
            print("Failed to save haptics setting: \(error)")
        }
    }
    
    func saveZoneArrowsEnabled() {
        do {
            try updateUC.setZoneArrowsEnabled(zoneArrowsEnabled)
        } catch {
            print("Failed to save zone arrows setting: \(error)")
        }
    }
    
    func saveInputDebounce() {
        do {
            try updateUC.setInputDebounce(ms: inputDebounceMs)
        } catch {
            print("Failed to save input debounce: \(error)")
        }
    }
    
    func resetProgress() {
        do {
            try resetUC.execute()
        } catch {
            print("Failed to reset progress: \(error)")
        }
    }
    
    func playTestSound() {
        // Play a test sound at current volume from slider
        SoundManager.shared.playSound(.levelComplete, volume: sfxVolume)
    }
}

// MARK: - Stats ViewModel

class StatsViewModel: ObservableObject {
    
    @Published private(set) var donutWorld: StatsSummary = StatsSummary(title: "", totalValue: 0, unit: "", slices: [])
    @Published private(set) var donutObstacle: StatsSummary = StatsSummary(title: "", totalValue: 0, unit: "", slices: [])
    @Published private(set) var timeline: StatsTimeline = StatsTimeline(title: "", yUnit: "", points: [])
    @Published private(set) var isLoading = false
    
    private let buildUC: BuildStatsUseCase
    
    init(buildUC: BuildStatsUseCase) {
        self.buildUC = buildUC
    }
    
    func load() {
        isLoading = true
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            do {
                let worldStats = try self?.buildUC.donutByWorld()
                let obstacleStats = try self?.buildUC.donutByObstacle()
                let timelineStats = try self?.buildUC.timeline(.byHourOfDay)
                
                DispatchQueue.main.async {
                    self?.donutWorld = worldStats ?? StatsSummary(title: "", totalValue: 0, unit: "", slices: [])
                    self?.donutObstacle = obstacleStats ?? StatsSummary(title: "", totalValue: 0, unit: "", slices: [])
                    self?.timeline = timelineStats ?? StatsTimeline(title: "", yUnit: "", points: [])
                    self?.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self?.isLoading = false
                }
                print("Failed to load stats: \(error)")
            }
        }
    }
}
