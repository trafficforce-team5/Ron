import Foundation
import CoreData

// MARK: - Repository Protocols

protocol LevelDefinitionRepository {
    func fetchLevel(id: String) throws -> LevelDefinition
    func fetchLevels(inWorld world: Int) throws -> [LevelDefinition]
    func nextLevelId(after id: String) -> String?
}

protocol ProgressRepository {
    func loadProgress() throws -> PlayerProgressModel
    func saveProgress(_ progress: PlayerProgressModel) throws
    func fetchResult(levelId: String) throws -> LevelResultModel?
    func upsertResult(_ result: LevelResultModel) throws
    func resetAll() throws
}

protocol SettingsRepository {
    func loadSettings() throws -> GameSettingsModel
    func saveSettings(_ settings: GameSettingsModel) throws
}

protocol StatsRepository {
    func fetchResultsAll() throws -> [LevelResultModel]
}

// MARK: - JSON Level Repository Implementation

class BundleLevelRepository: LevelDefinitionRepository {
    
    private let bundle: Bundle
    
    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }
    
    func fetchLevel(id: String) throws -> LevelDefinition {
        let worldNumber = extractWorldNumber(from: id)
        let levelNumber = extractLevelNumber(from: id)
        
        guard let url = bundle.url(
            forResource: "level_\(String(format: "%02d", levelNumber))",
            withExtension: "json",
            subdirectory: "Levels.bundle/world_\(worldNumber)"
        ) else {
            throw RepositoryError.levelNotFound(id)
        }
        
        let data = try Data(contentsOf: url)
        let definition = try JSONDecoder().decode(LevelDefinition.self, from: data)
        return definition
    }
    
    func fetchLevels(inWorld world: Int) throws -> [LevelDefinition] {
        print("fetchLevels for world \(world)")
        var levels: [LevelDefinition] = []
        
        for levelNum in 1...15 {
            let levelId = "W\(world)-L\(String(format: "%02d", levelNum))"
            do {
                let level = try fetchLevel(id: levelId)
                levels.append(level)
                print("Loaded level \(levelId)")
            } catch {
                print("Failed to load level \(levelId): \(error)")
            }
        }
        
        print("Loaded \(levels.count) levels for world \(world)")
        return levels
    }
    
    func nextLevelId(after id: String) -> String? {
        let worldNum = extractWorldNumber(from: id)
        let levelNum = extractLevelNumber(from: id)
        
        // Try next level in same world first
        if levelNum < 15 {
            let nextId = "W\(worldNum)-L\(String(format: "%02d", levelNum + 1))"
            // Check if level exists
            do {
                _ = try fetchLevel(id: nextId)
                return nextId
            } catch {
                print("Level \(nextId) not found, trying next world")
            }
        }
        
        // Try first level of next world
        if worldNum < 4 {
            let nextWorldId = "W\(worldNum + 1)-L01"
            do {
                _ = try fetchLevel(id: nextWorldId)
                return nextWorldId
            } catch {
                print("Level \(nextWorldId) not found")
            }
        }
        
        return nil
    }
    
    private func extractWorldNumber(from levelId: String) -> Int {
        let components = levelId.split(separator: "-")
        let worldPart = String(components[0]).dropFirst() // Remove 'W'
        return Int(worldPart) ?? 1
    }
    
    private func extractLevelNumber(from levelId: String) -> Int {
        let components = levelId.split(separator: "-")
        let levelPart = String(components[1]).dropFirst() // Remove 'L'
        return Int(levelPart) ?? 1
    }
}

// MARK: - CoreData Repository Implementation

class CoreDataProgressRepository: ProgressRepository {
    
    private let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    func loadProgress() throws -> PlayerProgressModel {
        print("CoreDataProgressRepository.loadProgress() called")
        let request: NSFetchRequest<PlayerProgressEntity> = PlayerProgressEntity.fetchRequest()
        
        do {
            let results = try context.fetch(request)
            print("Fetched \(results.count) progress entities")
            
            if let entity = results.first {
                let model = entity.toModel()
                print("Loaded existing progress: \(model.lastLevelId)")
                return model
            } else {
                // Create initial progress
                print("No progress found, creating initial")
                let initialProgress = PlayerProgressModel.initial
                try saveProgress(initialProgress)
                print("Initial progress created: \(initialProgress.lastLevelId)")
                return initialProgress
            }
        } catch {
            print("CoreData fetch error: \(error)")
            throw error
        }
    }
    
    func saveProgress(_ progress: PlayerProgressModel) throws {
        let request: NSFetchRequest<PlayerProgressEntity> = PlayerProgressEntity.fetchRequest()
        let results = try context.fetch(request)
        
        let entity: PlayerProgressEntity
        if let existingEntity = results.first {
            entity = existingEntity
        } else {
            entity = PlayerProgressEntity(context: context)
            entity.id = progress.id
            entity.createdAt = progress.createdAt
        }
        
        entity.lastLevelId = progress.lastLevelId
        entity.world1Completion = Int16(progress.world1Completion)
        entity.world2Completion = Int16(progress.world2Completion)
        entity.world3Completion = Int16(progress.world3Completion)
        entity.world4Completion = Int16(progress.world4Completion)
        entity.updatedAt = Date()
        
        try context.save()
    }
    
    func fetchResult(levelId: String) throws -> LevelResultModel? {
        let request: NSFetchRequest<LevelResultEntity> = LevelResultEntity.fetchRequest()
        request.predicate = NSPredicate(format: "levelId == %@", levelId)
        
        let results = try context.fetch(request)
        return results.first?.toModel()
    }
    
    func upsertResult(_ result: LevelResultModel) throws {
        let request: NSFetchRequest<LevelResultEntity> = LevelResultEntity.fetchRequest()
        request.predicate = NSPredicate(format: "levelId == %@", result.levelId)
        
        let results = try context.fetch(request)
        let entity: LevelResultEntity
        
        if let existingEntity = results.first {
            entity = existingEntity
        } else {
            entity = LevelResultEntity(context: context)
            entity.levelId = result.levelId
        }
        
        entity.bestMoves = Int16(result.bestMoves)
        entity.bestTimeMs = Int32(result.bestTimeMs)
        entity.deaths = Int16(result.deaths)
        entity.rank = Int16(result.rank.rawValue)
        entity.completedAt = result.completedAt
        
        try context.save()
    }
    
    func resetAll() throws {
        // Delete all progress
        let progressRequest: NSFetchRequest<NSFetchRequestResult> = PlayerProgressEntity.fetchRequest()
        let progressDeleteRequest = NSBatchDeleteRequest(fetchRequest: progressRequest)
        try context.execute(progressDeleteRequest)
        
        // Delete all results
        let resultsRequest: NSFetchRequest<NSFetchRequestResult> = LevelResultEntity.fetchRequest()
        let resultsDeleteRequest = NSBatchDeleteRequest(fetchRequest: resultsRequest)
        try context.execute(resultsDeleteRequest)
        
        try context.save()
    }
}

class CoreDataSettingsRepository: SettingsRepository {
    
    private let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    func loadSettings() throws -> GameSettingsModel {
        let request: NSFetchRequest<GameSettingsEntity> = GameSettingsEntity.fetchRequest()
        let results = try context.fetch(request)
        
        if let entity = results.first {
            return entity.toModel()
        } else {
            let defaultSettings = GameSettingsModel.defaultSettings
            try saveSettings(defaultSettings)
            return defaultSettings
        }
    }
    
    func saveSettings(_ settings: GameSettingsModel) throws {
        let request: NSFetchRequest<GameSettingsEntity> = GameSettingsEntity.fetchRequest()
        let results = try context.fetch(request)
        
        let entity: GameSettingsEntity
        if let existingEntity = results.first {
            entity = existingEntity
        } else {
            entity = GameSettingsEntity(context: context)
            entity.id = settings.id
            entity.createdAt = settings.createdAt
        }
        
        entity.sfxVolume = settings.sfxVolume
        entity.hapticsEnabled = settings.hapticsEnabled
        entity.zoneArrowsEnabled = settings.zoneArrowsEnabled
        entity.inputDebounceMs = Int16(settings.inputDebounceMs)
        entity.updatedAt = Date()
        
        try context.save()
    }
}

class CoreDataStatsRepository: StatsRepository {
    
    private let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    func fetchResultsAll() throws -> [LevelResultModel] {
        let request: NSFetchRequest<LevelResultEntity> = LevelResultEntity.fetchRequest()
        let results = try context.fetch(request)
        return results.map { $0.toModel() }
    }
}

// MARK: - Repository Errors

enum RepositoryError: Error {
    case levelNotFound(String)
    case dataCorrupted
    case saveError(Error)
    
    var localizedDescription: String {
        switch self {
        case .levelNotFound(let id):
            return "Level \(id) not found"
        case .dataCorrupted:
            return "Data corrupted"
        case .saveError(let error):
            return "Save error: \(error.localizedDescription)"
        }
    }
}

