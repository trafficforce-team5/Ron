import Foundation

// MARK: - Core Game Models

struct VelocityVector {
    var x: Double
    var y: Double
    
    static let zero = VelocityVector(x: 0, y: 0)
    
    mutating func scale(by factor: Double) {
        x *= factor
        y *= factor
    }
    
    var magnitude: Double {
        sqrt(x * x + y * y)
    }
}

struct GravityDirection {
    static let up = GravityDirection(x: 0, y: -1)
    static let down = GravityDirection(x: 0, y: 1)
    static let left = GravityDirection(x: -1, y: 0)
    static let right = GravityDirection(x: 1, y: 0)
    
    let x: Double
    let y: Double
}

struct BallPosition {
    var x: Double
    var y: Double
    
    mutating func apply(velocity: VelocityVector, deltaTime: Double) {
        x += velocity.x * deltaTime
        y += velocity.y * deltaTime
    }
}

// MARK: - Level Definition Models

struct LevelDefinition: Codable {
    let levelId: String
    let goals: LevelGoals
    let grid: GridConfig
    let start: Position
    let finish: FinishZone
    let objects: GameObjects
}

struct LevelGoals: Codable {
    let silverMoves: Int
    let goldMoves: Int
    let goldTimeSec: Int
}

struct GridConfig: Codable {
    let tile: Int
    let width: Int
    let height: Int
}

struct Position: Codable {
    let x: Int
    let y: Int
}

struct FinishZone: Codable {
    let x: Int
    let y: Int
    let shape: String
}

struct GameObjects: Codable {
    let walls: [WallObject]
    let spikes: [SpikeObject]
    let platforms: [PlatformObject]
    let portals: [PortalObject]
    let keys: [KeyObject]
    let doors: [DoorObject]
}

struct WallObject: Codable {
    let x: Int
    let y: Int
    let w: Int
    let h: Int
}

struct SpikeObject: Codable {
    let x: Int
    let y: Int
    let dir: String
}

struct PlatformObject: Codable {
    let type: String
    let from: Position?
    let to: Position?
    let center: Position?
    let speed: Double?
    let amp: Double?
    let period: Double?
}

struct PortalObject: Codable {
    let id: String
    let a: Position
    let b: Position
}

struct KeyObject: Codable {
    let x: Int
    let y: Int
}

struct DoorObject: Codable {
    let x: Int
    let y: Int
    let w: Int
    let h: Int
    let requiredKeys: Int
}

// MARK: - Player Progress Models

struct PlayerProgressModel {
    let id: UUID
    var lastLevelId: String
    var world1Completion: Int
    var world2Completion: Int
    var world3Completion: Int
    var world4Completion: Int
    let createdAt: Date
    var updatedAt: Date
    
    static let initial = PlayerProgressModel(
        id: UUID(),
        lastLevelId: "W1-L01",
        world1Completion: 0,
        world2Completion: 0,
        world3Completion: 0,
        world4Completion: 0,
        createdAt: Date(),
        updatedAt: Date()
    )
}

struct LevelResultModel {
    let levelId: String
    let bestMoves: Int
    let bestTimeMs: Int
    let deaths: Int
    let rank: RankType
    let completedAt: Date
}

enum RankType: Int, CaseIterable {
    case none = 0
    case bronze = 1
    case silver = 2
    case gold = 3
    
    var displayName: String {
        switch self {
        case .none: return "Not Completed"
        case .bronze: return "Bronze"
        case .silver: return "Silver"
        case .gold: return "Gold"
        }
    }
}

struct GameSettingsModel {
    let id: UUID
    var sfxVolume: Float
    var hapticsEnabled: Bool
    var zoneArrowsEnabled: Bool
    var inputDebounceMs: Int
    let createdAt: Date
    var updatedAt: Date
    
    static let defaultSettings = GameSettingsModel(
        id: UUID(),
        sfxVolume: 0.7,
        hapticsEnabled: true,
        zoneArrowsEnabled: false,
        inputDebounceMs: 225,
        createdAt: Date(),
        updatedAt: Date()
    )
}

// MARK: - Game Runtime Models

struct LevelRuntimeContext {
    let definition: LevelDefinition
    let ballStartPosition: BallPosition
    var currentBallPosition: BallPosition
    var currentVelocity: VelocityVector
    var currentGravity: GravityDirection
    var collectedKeys: Set<String>
    var openDoors: Set<String>
    var activePlatforms: [String: PlatformState]
    
    init(definition: LevelDefinition) {
        self.definition = definition
        let startPos = BallPosition(
            x: Double(definition.start.x * definition.grid.tile + definition.grid.tile/2),
            y: Double(definition.start.y * definition.grid.tile + definition.grid.tile/2)
        )
        self.ballStartPosition = startPos
        self.currentBallPosition = startPos
        self.currentVelocity = .zero
        self.currentGravity = GravityDirection(x: 0, y: 0) // Start with no gravity
        self.collectedKeys = Set()
        self.openDoors = Set()
        self.activePlatforms = [:]
        
        print("Level context initialized:")
        print("Start position: (\(startPos.x), \(startPos.y))")
        print("Initial gravity: (\(currentGravity.x), \(currentGravity.y))")
        print("Initial velocity: (\(currentVelocity.x), \(currentVelocity.y))")
    }
}

struct PlatformState {
    var currentPosition: Position
    var direction: Int // 1 or -1 for movement direction
    var timeOffset: Double
}

// MARK: - Statistics Models

struct StatsSlice: Identifiable {
    enum Kind { case category, world, obstacle, custom }
    let id: String
    let label: String
    let value: Double
    let fraction: Double
    let kind: Kind
}

struct StatsTimelinePoint: Identifiable {
    let id: UUID = UUID()
    let timestamp: Date
    let value: Double
    let bucketLabel: String
}

struct StatsSummary {
    let title: String
    let totalValue: Double
    let unit: String
    let slices: [StatsSlice]
}

struct StatsTimeline {
    let title: String
    let yUnit: String
    let points: [StatsTimelinePoint]
}

enum TimelineKind {
    case byHourOfDay
    case bySession
    case byDay
}

// MARK: - UI Models

struct WorldItem: Identifiable {
    let id: Int
    let name: String
    let levels: [LevelItem]
    let completion: Int
    let totalLevels: Int
    let isUnlocked: Bool
}

struct LevelItem: Identifiable {
    let id: String
    let number: Int
    let isUnlocked: Bool
    let rank: RankType
    let bestMoves: Int?
    let bestTime: Int?
}

// MARK: - Use Case Input/Output Models

struct CompleteLevelInput {
    let levelId: String
    let moves: Int
    let timeMs: Int
    let deaths: Int
}

struct CompleteLevelResult {
    let achievedRank: RankType
    let improved: Bool
    let nextLevelId: String?
    let wasFirstCompletion: Bool
}
