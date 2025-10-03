import Foundation
import UIKit
import AVFoundation
import CoreHaptics
import AudioToolbox

// MARK: - Game Scene Controller Protocol

protocol GameSceneControlling {
    func build(level: LevelDefinition)
    func setGravity(_ direction: GravityDirection)
    func restart()
    func pause(_ flag: Bool)
    
    var onDeath: (() -> Void)? { get set }
    var onFirstMove: (() -> Void)? { get set }
    var onFinish: (() -> Void)? { get set }
    var onKeyCollected: (() -> Void)? { get set }
    var onPortalUsed: (() -> Void)? { get set }
}

// MARK: - Game Controller Implementation

class QuantumGameController: ObservableObject, GameSceneControlling {
    
    // MARK: - Properties
    
    private var context: LevelRuntimeContext?
    private let physicsEngine = BallPhysicsEngine()
    private var displayLink: CADisplayLink?
    private var lastUpdateTime: CFTimeInterval = 0
    private var gameTime: Double = 0
    private var isPaused = false
    private var hasStarted = false
    
    // Audio & Haptics
    private var audioEngine: AVAudioEngine?
    private var hapticEngine: CHHapticEngine?
    private let feedbackGenerator = UIImpactFeedbackGenerator(style: .light)
    
    // Settings
    private var sfxEnabled = true
    private var hapticsEnabled = true
    private var lastGravityChangeTime: Double = 0
    private var debounceInterval: Double = 0.1 // Reduced for more responsive controls
    
    // Callbacks
    var onDeath: (() -> Void)?
    var onFirstMove: (() -> Void)?
    var onFinish: (() -> Void)?
    var onKeyCollected: (() -> Void)?
    var onPortalUsed: (() -> Void)?
    
    // MARK: - Initialization
    
    init() {
        setupAudio()
        setupHaptics()
        setupDisplayLink()
    }
    
    deinit {
        displayLink?.invalidate()
        audioEngine?.stop()
    }
    
    // MARK: - GameSceneControlling Implementation
    
    func build(level: LevelDefinition) {
        print("QuantumGameController.build called for level: \(level.levelId)")
        context = LevelRuntimeContext(definition: level)
        gameTime = 0
        hasStarted = false
        lastGravityChangeTime = 0
        
        // Reset physics state
        if var ctx = context {
            ctx.currentVelocity = .zero
            ctx.currentGravity = GravityDirection(x: 0, y: 0) // No gravity until first tap
            ctx.collectedKeys.removeAll()
            ctx.openDoors.removeAll()
            ctx.activePlatforms.removeAll()
            context = ctx
            print("Physics state reset, ball at: (\(ctx.currentBallPosition.x), \(ctx.currentBallPosition.y))")
            print("Initial gravity set to: (\(ctx.currentGravity.x), \(ctx.currentGravity.y))")
        }
        
        // Update published ball position
        updatePublishedBallPosition()
        
        resume()
        print("Game controller resumed, ready for input")
    }
    
    func setGravity(_ direction: GravityDirection) {
        print("QuantumGameController.setGravity called with: x=\(direction.x), y=\(direction.y)")
        
        guard context != nil else {
            print("No context available")
            return
        }
        
        guard !isPaused else {
            print("Game is paused, ignoring gravity change")
            return
        }
        
        let currentTime = gameTime
        print("Current game time: \(currentTime), last change: \(lastGravityChangeTime)")
        
        // Check debounce
        if currentTime - lastGravityChangeTime < debounceInterval {
            print("Debounce active, ignoring gravity change")
            return
        }
        
        lastGravityChangeTime = currentTime
        
        // First move callback
        if !hasStarted {
            print("First move detected")
            hasStarted = true
            onFirstMove?()
        }
        
        // Update gravity directly in context
        print("Setting gravity from (\(context!.currentGravity.x), \(context!.currentGravity.y)) to (\(direction.x), \(direction.y))")
        context!.currentGravity = direction
        
        // Anti-stuck mechanism: give immediate impulse in new direction
        let currentSpeed = context!.currentVelocity.magnitude
        if currentSpeed < 30.0 {
            let impulse = 40.0
            context!.currentVelocity.x += direction.x * impulse
            context!.currentVelocity.y += direction.y * impulse
            print("Applied immediate impulse to prevent sticking: velocity now (\(context!.currentVelocity.x), \(context!.currentVelocity.y))")
        }
        
        // Verify the change was applied
        print("Gravity change verified: (\(context!.currentGravity.x), \(context!.currentGravity.y))")
        
        // Feedback
        playGravityChangeSound()
        if hapticsEnabled {
            feedbackGenerator.impactOccurred()
        }
        
        print("Gravity change completed")
    }
    
    func restart() {
        guard let definition = context?.definition else { return }
        build(level: definition)
    }
    
    func pause(_ flag: Bool) {
        isPaused = flag
        if flag {
            displayLink?.isPaused = true
        } else {
            resume()
        }
    }
    
    // MARK: - Game Loop
    
    private func setupDisplayLink() {
        displayLink = CADisplayLink(target: self, selector: #selector(gameLoop))
        displayLink?.add(to: .main, forMode: .common)
    }
    
    private func resume() {
        displayLink?.isPaused = false
        lastUpdateTime = CACurrentMediaTime()
    }
    
    @objc private func gameLoop() {
        guard var ctx = context,
              !isPaused else { return }
        
        let currentTime = CACurrentMediaTime()
        let deltaTime = currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        
        // Limit delta time to prevent large jumps
        let clampedDelta = min(deltaTime, 1.0 / 30.0)
        gameTime += clampedDelta
        
        // Debug every few seconds
        if Int(gameTime) % 3 == 0 && Int(gameTime * 10) % 10 == 0 {
            print("Game loop running - time: \(gameTime)")
            print("Ball position: (\(ctx.currentBallPosition.x), \(ctx.currentBallPosition.y))")
            print("Ball velocity: (\(ctx.currentVelocity.x), \(ctx.currentVelocity.y))")
            print("Current gravity: (\(ctx.currentGravity.x), \(ctx.currentGravity.y))")
            print("Last gravity change time: \(lastGravityChangeTime)")
        }
        
        // Store previous state for collision detection
        let previousBallPosition = ctx.currentBallPosition
        let previousCollectedKeys = ctx.collectedKeys.count
        
        // Update physics
        physicsEngine.update(
            context: &ctx,
            deltaTime: clampedDelta,
            currentTime: gameTime
        )
        
        // Check for events
        checkForDeath(context: ctx)
        checkForKeyCollection(
            previous: previousCollectedKeys,
            current: ctx.collectedKeys.count
        )
        checkForPortalUsage(
            previous: previousBallPosition,
            current: ctx.currentBallPosition
        )
        checkForFinish(context: ctx)
        
        context = ctx
        
        // Update published ball position for UI
        updatePublishedBallPosition()
    }
    
    // MARK: - Event Checking
    
    private func checkForDeath(context: LevelRuntimeContext) {
        let ballRect = CGRect(
            x: context.currentBallPosition.x - PhysicsConstants.ballRadius,
            y: context.currentBallPosition.y - PhysicsConstants.ballRadius,
            width: PhysicsConstants.ballRadius * 2,
            height: PhysicsConstants.ballRadius * 2
        )
        
        for spike in context.definition.objects.spikes {
            let spikeRect = CGRect(
                x: Double(spike.x * context.definition.grid.tile),
                y: Double(spike.y * context.definition.grid.tile),
                width: Double(context.definition.grid.tile),
                height: Double(context.definition.grid.tile)
            )
            
            if ballRect.intersects(spikeRect) {
                handleDeath()
                return
            }
        }
        
        // Check bounds death
        let bounds = CGRect(
            x: 0,
            y: 0,
            width: Double(context.definition.grid.width * context.definition.grid.tile),
            height: Double(context.definition.grid.height * context.definition.grid.tile)
        )
        
        if !bounds.contains(CGPoint(x: context.currentBallPosition.x, y: context.currentBallPosition.y)) {
            handleDeath()
        }
    }
    
    private func checkForKeyCollection(previous: Int, current: Int) {
        if current > previous {
            playKeyCollectedSound()
            if hapticsEnabled {
                playKeyHaptic()
            }
            onKeyCollected?()
        }
    }
    
    private func checkForPortalUsage(previous: BallPosition, current: BallPosition) {
        let distance = sqrt(
            pow(current.x - previous.x, 2) + pow(current.y - previous.y, 2)
        )
        
        // If ball moved a large distance instantly, likely portal teleport
        if distance > 100 {
            playPortalSound()
            if hapticsEnabled {
                playPortalHaptic()
            }
            onPortalUsed?()
        }
    }
    
    private func checkForFinish(context: LevelRuntimeContext) {
        let ballCenter = context.currentBallPosition
        let finishCenter = CGPoint(
            x: Double(context.definition.finish.x * context.definition.grid.tile + context.definition.grid.tile / 2),
            y: Double(context.definition.finish.y * context.definition.grid.tile + context.definition.grid.tile / 2)
        )
        
        let distance = sqrt(
            pow(ballCenter.x - finishCenter.x, 2) + pow(ballCenter.y - finishCenter.y, 2)
        )
        
        if distance < PhysicsConstants.ballRadius + 20 {
            handleFinish()
        }
    }
    
    // MARK: - Event Handlers
    
    private func handleDeath() {
        playDeathSound()
        if hapticsEnabled {
            playDeathHaptic()
        }
        
        pause(true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.onDeath?()
        }
    }
    
    private func handleFinish() {
        playFinishSound()
        if hapticsEnabled {
            playFinishHaptic()
        }
        
        pause(true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.onFinish?()
        }
    }
    
    // MARK: - Audio Setup
    
    private func setupAudio() {
        audioEngine = AVAudioEngine()
        
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session setup failed: \(error)")
        }
    }
    
    // MARK: - Haptics Setup
    
    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        
        do {
            hapticEngine = try CHHapticEngine()
            try hapticEngine?.start()
        } catch {
            print("Haptic engine setup failed: \(error)")
        }
    }
    
    // MARK: - Audio Methods
    
    private func playGravityChangeSound() {
        guard sfxEnabled else { return }
        // Simple system sound for now
        AudioServicesPlaySystemSound(1104)
    }
    
    private func playKeyCollectedSound() {
        guard sfxEnabled else { return }
        AudioServicesPlaySystemSound(1103)
    }
    
    private func playPortalSound() {
        guard sfxEnabled else { return }
        AudioServicesPlaySystemSound(1105)
    }
    
    private func playDeathSound() {
        guard sfxEnabled else { return }
        AudioServicesPlaySystemSound(1006)
    }
    
    private func playFinishSound() {
        guard sfxEnabled else { return }
        AudioServicesPlaySystemSound(1001)
    }
    
    // MARK: - Haptic Methods
    
    private func playKeyHaptic() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
    }
    
    private func playPortalHaptic() {
        let impact = UIImpactFeedbackGenerator(style: .heavy)
        impact.impactOccurred()
    }
    
    private func playDeathHaptic() {
        let notification = UINotificationFeedbackGenerator()
        notification.notificationOccurred(.error)
    }
    
    private func playFinishHaptic() {
        let notification = UINotificationFeedbackGenerator()
        notification.notificationOccurred(.success)
    }
    
    // MARK: - Settings Update
    
    func updateSettings(sfx: Bool, haptics: Bool, debounce: Double) {
        sfxEnabled = sfx
        hapticsEnabled = haptics
        debounceInterval = debounce / 1000.0 // Convert ms to seconds
    }
    
    // MARK: - State Access
    
    var currentContext: LevelRuntimeContext? {
        return context
    }
    
    var isGamePaused: Bool {
        return isPaused
    }
    
    var currentGameTime: Double {
        return gameTime
    }
    
    // MARK: - Ball Position Publishing
    
    @Published var ballPosition: BallPosition = BallPosition(x: 144, y: 192)
    
    private func updatePublishedBallPosition() {
        if let ctx = context {
            ballPosition = ctx.currentBallPosition
        }
    }
}
