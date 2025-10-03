import Foundation

// MARK: - Use Case Protocols

protocol StartLevelUseCase {
    func execute(levelId: String) throws -> LevelRuntimeContext
}

protocol CompleteLevelUseCase {
    @discardableResult
    func execute(input: CompleteLevelInput) throws -> CompleteLevelResult
}

protocol UpdateSettingsUseCase {
    func setSfxVolume(_ volume: Float) throws
    func setHapticsEnabled(_ enabled: Bool) throws
    func setZoneArrowsEnabled(_ enabled: Bool) throws
    func setInputDebounce(ms: Int) throws
}

protocol LoadProgressUseCase {
    func execute() throws -> PlayerProgressModel
}

protocol ResetProgressUseCase {
    func execute() throws
}

protocol BuildStatsUseCase {
    func donutByWorld() throws -> StatsSummary
    func donutByObstacle() throws -> StatsSummary
    func topLevelsByTime(limit: Int) throws -> [StatsSlice]
    func timeline(_ kind: TimelineKind) throws -> StatsTimeline
}

// MARK: - Use Case Implementations

class DefaultStartLevelUseCase: StartLevelUseCase {
    
    private let levelRepo: LevelDefinitionRepository
    
    init(levelRepo: LevelDefinitionRepository) {
        self.levelRepo = levelRepo
    }
    
    func execute(levelId: String) throws -> LevelRuntimeContext {
        let definition = try levelRepo.fetchLevel(id: levelId)
        return LevelRuntimeContext(definition: definition)
    }
}

class DefaultCompleteLevelUseCase: CompleteLevelUseCase {
    
    private let progressRepo: ProgressRepository
    private let levelRepo: LevelDefinitionRepository
    
    init(progressRepo: ProgressRepository, levelRepo: LevelDefinitionRepository) {
        self.progressRepo = progressRepo
        self.levelRepo = levelRepo
    }
    
    func execute(input: CompleteLevelInput) throws -> CompleteLevelResult {
        // Load level definition to get goals
        let definition = try levelRepo.fetchLevel(id: input.levelId)
        let goals = definition.goals
        
        // Calculate achieved rank
        let achievedRank = calculateRank(
            moves: input.moves,
            timeMs: input.timeMs,
            goals: goals
        )
        
        // Check if this is an improvement
        let existingResult = try? progressRepo.fetchResult(levelId: input.levelId)
        let improved = isImprovement(
            newRank: achievedRank,
            newMoves: input.moves,
            newTime: input.timeMs,
            existing: existingResult
        )
        
        let wasFirstCompletion = existingResult == nil
        
        // Save result if improved or first completion
        if improved || wasFirstCompletion {
            let result = LevelResultModel(
                levelId: input.levelId,
                bestMoves: input.moves,
                bestTimeMs: input.timeMs,
                deaths: input.deaths,
                rank: achievedRank,
                completedAt: Date()
            )
            try progressRepo.upsertResult(result)
        }
        
        // Update progress if first completion
        if wasFirstCompletion {
            var progress = try progressRepo.loadProgress()
            updateProgressCompletion(progress: &progress, levelId: input.levelId)
            
            let nextLevel = levelRepo.nextLevelId(after: input.levelId)
            if let next = nextLevel {
                progress.lastLevelId = next
            }
            
            try progressRepo.saveProgress(progress)
        }
        
        let nextLevelId = levelRepo.nextLevelId(after: input.levelId)
        
        return CompleteLevelResult(
            achievedRank: achievedRank,
            improved: improved,
            nextLevelId: nextLevelId,
            wasFirstCompletion: wasFirstCompletion
        )
    }
    
    private func calculateRank(moves: Int, timeMs: Int, goals: LevelGoals) -> RankType {
        let timeSec = Double(timeMs) / 1000.0
        
        if moves <= goals.goldMoves && timeSec <= Double(goals.goldTimeSec) {
            return .gold
        } else if moves <= goals.silverMoves {
            return .silver
        } else {
            return .bronze
        }
    }
    
    private func isImprovement(
        newRank: RankType,
        newMoves: Int,
        newTime: Int,
        existing: LevelResultModel?
    ) -> Bool {
        guard let existing = existing else { return true }
        
        // Better rank is always an improvement
        if newRank.rawValue > existing.rank.rawValue {
            return true
        }
        
        // Same rank but fewer moves or less time
        if newRank == existing.rank {
            return newMoves < existing.bestMoves || newTime < existing.bestTimeMs
        }
        
        return false
    }
    
    private func updateProgressCompletion(progress: inout PlayerProgressModel, levelId: String) {
        let worldNumber = extractWorldNumber(from: levelId)
        
        switch worldNumber {
        case 1:
            progress.world1Completion += 1
        case 2:
            progress.world2Completion += 1
        case 3:
            progress.world3Completion += 1
        case 4:
            progress.world4Completion += 1
        default:
            break
        }
        
        progress.updatedAt = Date()
    }
    
    private func extractWorldNumber(from levelId: String) -> Int {
        let components = levelId.split(separator: "-")
        let worldPart = String(components[0]).dropFirst()
        return Int(worldPart) ?? 1
    }
}

class DefaultUpdateSettingsUseCase: UpdateSettingsUseCase {
    
    private let settingsRepo: SettingsRepository
    
    init(settingsRepo: SettingsRepository) {
        self.settingsRepo = settingsRepo
    }
    
    func setSfxVolume(_ volume: Float) throws {
        var settings = try settingsRepo.loadSettings()
        settings.sfxVolume = max(0.0, min(1.0, volume))
        settings.updatedAt = Date()
        try settingsRepo.saveSettings(settings)
    }
    
    func setHapticsEnabled(_ enabled: Bool) throws {
        var settings = try settingsRepo.loadSettings()
        settings.hapticsEnabled = enabled
        settings.updatedAt = Date()
        try settingsRepo.saveSettings(settings)
    }
    
    func setZoneArrowsEnabled(_ enabled: Bool) throws {
        var settings = try settingsRepo.loadSettings()
        settings.zoneArrowsEnabled = enabled
        settings.updatedAt = Date()
        try settingsRepo.saveSettings(settings)
    }
    
    func setInputDebounce(ms: Int) throws {
        var settings = try settingsRepo.loadSettings()
        settings.inputDebounceMs = max(150, min(300, ms))
        settings.updatedAt = Date()
        try settingsRepo.saveSettings(settings)
    }
}

class DefaultLoadProgressUseCase: LoadProgressUseCase {
    
    private let progressRepo: ProgressRepository
    
    init(progressRepo: ProgressRepository) {
        self.progressRepo = progressRepo
    }
    
    func execute() throws -> PlayerProgressModel {
        return try progressRepo.loadProgress()
    }
}

class DefaultResetProgressUseCase: ResetProgressUseCase {
    
    private let progressRepo: ProgressRepository
    
    init(progressRepo: ProgressRepository) {
        self.progressRepo = progressRepo
    }
    
    func execute() throws {
        try progressRepo.resetAll()
    }
}

class DefaultBuildStatsUseCase: BuildStatsUseCase {
    
    private let statsRepo: StatsRepository
    
    init(statsRepo: StatsRepository) {
        self.statsRepo = statsRepo
    }
    
    func donutByWorld() throws -> StatsSummary {
        let results = try statsRepo.fetchResultsAll()
        
        var worldTimes: [Int: Double] = [1: 0, 2: 0, 3: 0, 4: 0]
        var totalTime: Double = 0
        
        for result in results {
            let worldNum = extractWorldNumber(from: result.levelId)
            let timeInSec = Double(result.bestTimeMs) / 1000.0
            worldTimes[worldNum, default: 0] += timeInSec
            totalTime += timeInSec
        }
        
        let slices = worldTimes.compactMap { (world, time) -> StatsSlice? in
            guard time > 0 else { return nil }
            return StatsSlice(
                id: "world\(world)",
                label: "World \(world)",
                value: time,
                fraction: totalTime > 0 ? time / totalTime : 0,
                kind: .world
            )
        }.sorted { $0.value > $1.value }
        
        return StatsSummary(
            title: "Time by World",
            totalValue: totalTime,
            unit: "sec",
            slices: slices
        )
    }
    
    func donutByObstacle() throws -> StatsSummary {
        let results = try statsRepo.fetchResultsAll()
        
        var spikesDeaths = 0.0
        var platformTime = 0.0
        var portalUsage = 0.0
        
        for result in results {
            spikesDeaths += Double(result.deaths)
            // Simplified heuristic for platform/portal usage
            if result.levelId.contains("W2") || result.levelId.contains("W4") {
                platformTime += Double(result.bestTimeMs) / 1000.0 * 0.3
            }
            if result.levelId.contains("W3") || result.levelId.contains("W4") {
                portalUsage += Double(result.bestTimeMs) / 1000.0 * 0.2
            }
        }
        
        let total = spikesDeaths + platformTime + portalUsage
        
        let slices: [StatsSlice] = [
            StatsSlice(
                id: "spikes",
                label: "Spike Deaths",
                value: spikesDeaths,
                fraction: total > 0 ? spikesDeaths / total : 0,
                kind: .obstacle
            ),
            StatsSlice(
                id: "platforms",
                label: "Platform Time",
                value: platformTime,
                fraction: total > 0 ? platformTime / total : 0,
                kind: .obstacle
            ),
            StatsSlice(
                id: "portals",
                label: "Portal Usage",
                value: portalUsage,
                fraction: total > 0 ? portalUsage / total : 0,
                kind: .obstacle
            )
        ].filter { $0.value > 0 }
        
        return StatsSummary(
            title: "Challenge Distribution",
            totalValue: total,
            unit: "points",
            slices: slices
        )
    }
    
    func topLevelsByTime(limit: Int) throws -> [StatsSlice] {
        let results = try statsRepo.fetchResultsAll()
        
        return results
            .sorted { $0.bestTimeMs > $1.bestTimeMs }
            .prefix(limit)
            .map { result in
                StatsSlice(
                    id: result.levelId,
                    label: result.levelId,
                    value: Double(result.bestTimeMs) / 1000.0,
                    fraction: 1.0,
                    kind: .custom
                )
            }
    }
    
    func timeline(_ kind: TimelineKind) throws -> StatsTimeline {
        let results = try statsRepo.fetchResultsAll()
        
        switch kind {
        case .byHourOfDay:
            return buildHourlyTimeline(results: results)
        case .bySession:
            return buildSessionTimeline(results: results)
        case .byDay:
            return buildDailyTimeline(results: results)
        }
    }
    
    private func buildHourlyTimeline(results: [LevelResultModel]) -> StatsTimeline {
        var hourlyData: [Int: [Double]] = [:]
        
        for result in results {
            let hour = Calendar.current.component(.hour, from: result.completedAt)
            let time = Double(result.bestTimeMs) / 1000.0
            hourlyData[hour, default: []].append(time)
        }
        
        let points = hourlyData.map { (hour, times) in
            let avgTime = times.reduce(0, +) / Double(times.count)
            return StatsTimelinePoint(
                timestamp: Date(),
                value: avgTime,
                bucketLabel: "\(hour):00"
            )
        }.sorted { $0.bucketLabel < $1.bucketLabel }
        
        return StatsTimeline(
            title: "Average Time by Hour",
            yUnit: "seconds",
            points: points
        )
    }
    
    private func buildSessionTimeline(results: [LevelResultModel]) -> StatsTimeline {
        // Simplified session grouping
        let sortedResults = results.sorted { $0.completedAt < $1.completedAt }
        let points = sortedResults.enumerated().map { (index, result) in
            StatsTimelinePoint(
                timestamp: result.completedAt,
                value: Double(result.bestTimeMs) / 1000.0,
                bucketLabel: "Session \(index + 1)"
            )
        }
        
        return StatsTimeline(
            title: "Time by Session",
            yUnit: "seconds",
            points: points
        )
    }
    
    private func buildDailyTimeline(results: [LevelResultModel]) -> StatsTimeline {
        var dailyData: [String: [Double]] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd"
        
        for result in results {
            let dayKey = formatter.string(from: result.completedAt)
            let time = Double(result.bestTimeMs) / 1000.0
            dailyData[dayKey, default: []].append(time)
        }
        
        let points = dailyData.map { (day, times) in
            let avgTime = times.reduce(0, +) / Double(times.count)
            return StatsTimelinePoint(
                timestamp: Date(),
                value: avgTime,
                bucketLabel: day
            )
        }.sorted { $0.bucketLabel < $1.bucketLabel }
        
        return StatsTimeline(
            title: "Average Time by Day",
            yUnit: "seconds",
            points: points
        )
    }
    
    private func extractWorldNumber(from levelId: String) -> Int {
        let components = levelId.split(separator: "-")
        let worldPart = String(components[0]).dropFirst()
        return Int(worldPart) ?? 1
    }
}
