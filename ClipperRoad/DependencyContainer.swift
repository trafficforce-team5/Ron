import Foundation
import CoreData

// MARK: - Dependency Container

class DependencyContainer: ObservableObject {
    
    static let shared = DependencyContainer()
    
    // MARK: - Core Data Stack
    
    lazy var persistentContainer: NSPersistentContainer = {
        print("Initializing CoreData container")
        let container = NSPersistentContainer(name: "ClipperRoad")
        container.loadPersistentStores { storeDescription, error in
            if let error = error as NSError? {
                print("Core Data error: \(error), \(error.userInfo)")
                fatalError("Core Data error: \(error), \(error.userInfo)")
            } else {
                print("CoreData store loaded successfully: \(storeDescription)")
            }
        }
        return container
    }()
    
    private var context: NSManagedObjectContext {
        return persistentContainer.viewContext
    }
    
    // MARK: - Repositories
    
    lazy var levelRepository: LevelDefinitionRepository = {
        return BundleLevelRepository()
    }()
    
    lazy var progressRepository: ProgressRepository = {
        return CoreDataProgressRepository(context: context)
    }()
    
    lazy var settingsRepository: SettingsRepository = {
        return CoreDataSettingsRepository(context: context)
    }()
    
    lazy var statsRepository: StatsRepository = {
        return CoreDataStatsRepository(context: context)
    }()
    
    // MARK: - Use Cases
    
    lazy var startLevelUseCase: StartLevelUseCase = {
        return DefaultStartLevelUseCase(levelRepo: levelRepository)
    }()
    
    lazy var completeLevelUseCase: CompleteLevelUseCase = {
        return DefaultCompleteLevelUseCase(
            progressRepo: progressRepository,
            levelRepo: levelRepository
        )
    }()
    
    lazy var updateSettingsUseCase: UpdateSettingsUseCase = {
        return DefaultUpdateSettingsUseCase(settingsRepo: settingsRepository)
    }()
    
    lazy var loadProgressUseCase: LoadProgressUseCase = {
        return DefaultLoadProgressUseCase(progressRepo: progressRepository)
    }()
    
    lazy var resetProgressUseCase: ResetProgressUseCase = {
        return DefaultResetProgressUseCase(progressRepo: progressRepository)
    }()
    
    lazy var buildStatsUseCase: BuildStatsUseCase = {
        return DefaultBuildStatsUseCase(statsRepo: statsRepository)
    }()
    
    // MARK: - Game Controller
    
    lazy var gameController: GameSceneControlling = {
        return QuantumGameController()
    }()
    
    // MARK: - Simple Ball Controller
    
    lazy var ballController: SimpleBallController = {
        return SimpleBallController()
    }()
    
    // MARK: - View Models
    
    lazy var mainMenuViewModel: MainMenuViewModel = {
        return MainMenuViewModel(loadProgress: loadProgressUseCase)
    }()
    
    lazy var levelSelectViewModel: LevelSelectViewModel = {
        return LevelSelectViewModel(
            progressRepo: progressRepository,
            levelRepo: levelRepository
        )
    }()
    
    lazy var gameViewModel: GameViewModel = {
        return GameViewModel(
            startUC: startLevelUseCase,
            completeUC: completeLevelUseCase,
            gameController: gameController,
            ballController: ballController,
            settingsRepo: settingsRepository
        )
    }()
    
    lazy var settingsViewModel: SettingsViewModel = {
        return SettingsViewModel(
            updateUC: updateSettingsUseCase,
            settingsRepo: settingsRepository,
            resetUC: resetProgressUseCase
        )
    }()
    
    lazy var statsViewModel: StatsViewModel = {
        return StatsViewModel(buildUC: buildStatsUseCase)
    }()
    
    // MARK: - Initialization
    
    private init() {
        setupInitialData()
        // Initialize SoundManager with settings repository
        SoundManager.shared.configure(settingsRepo: settingsRepository)
    }
    
    // MARK: - Setup
    
    private func setupInitialData() {
        print("DependencyContainer.setupInitialData() called")
        
        // Ensure settings are initialized
        do {
            let settings = try settingsRepository.loadSettings()
            print("Settings loaded: volume=\(settings.sfxVolume)")
        } catch {
            print("Error loading settings: \(error)")
        }
        
        // Ensure progress is initialized
        do {
            let progress = try progressRepository.loadProgress()
            print("Progress loaded in setup: \(progress.lastLevelId)")
        } catch {
            print("Error loading progress in setup: \(error)")
        }
    }
    
    // MARK: - Core Data Saving
    
    func saveContext() {
        let context = persistentContainer.viewContext
        
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
}
