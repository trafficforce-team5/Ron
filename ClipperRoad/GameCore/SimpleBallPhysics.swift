import Foundation
import CoreGraphics
import UIKit
import QuartzCore

// MARK: - Simple Physics Constants

struct SimpleBallPhysics {
    static let baseSpeed: Double = 120.0 // pt/s - constant movement speed
    static let ballRadius: Double = 12.0 // pt - smaller for better movement
    static let damping: Double = 0.98 // Velocity damping per frame
    static let smoothingFactor: Double = 0.25 // Increased for smoother movement
    static let rotationMultiplier: Double = 0.05 // For ball rotation based on velocity
}

// MARK: - Simple Ball State

class SimpleBallController: ObservableObject {
    
    @Published var ballPosition = CGPoint(x: 144, y: 192)
    @Published var ballRotation: Double = 0 // For ball rotation animation
    @Published var ballScale: Double = 1.0 // For bounce/squeeze effects
    @Published var collectedKeys: Set<String> = []
    
    private var velocity = CGVector(dx: 0, dy: 0)
    private var currentGravity = CGVector(dx: 0, dy: 0)
    private var isActive = false
    private var currentLevel: LevelDefinition?
    private var finishPosition: CGPoint?
    
    // For smooth movement
    private var targetPosition = CGPoint(x: 144, y: 192)
    private var actualPosition = CGPoint(x: 144, y: 192)
    
    // For smooth animations
    private var targetRotation: Double = 0
    private var targetScale: Double = 1.0
    private var rotationVelocity: Double = 0
    
    private var displayLink: CADisplayLink?
    
    // Callbacks
    var onFinish: (() -> Void)?
    var onDeath: (() -> Void)?
    
    // MARK: - Initialization
    
    init() {
        setupDisplayLink()
    }
    
    deinit {
        displayLink?.invalidate()
    }
    
    // MARK: - Control
    
    func startLevel(startPosition: CGPoint) {
        ballPosition = startPosition
        targetPosition = startPosition
        actualPosition = startPosition
        velocity = CGVector(dx: 0, dy: 0)
        currentGravity = CGVector(dx: 0, dy: 0)
        collectedKeys = []
        
        // Reset animation properties
        ballRotation = 0
        ballScale = 1.0
        targetRotation = 0
        targetScale = 1.0
        rotationVelocity = 0
        
        isActive = true
        resume()
    }
    
    func setLevel(_ level: LevelDefinition) {
        currentLevel = level
        
        // Calculate finish position
        finishPosition = CGPoint(
            x: Double(level.finish.x * level.grid.tile + level.grid.tile/2),
            y: Double(level.finish.y * level.grid.tile + level.grid.tile/2)
        )
    }
    
    func setGravity(direction: GravityDirection) {
        // Set new gravity direction
        currentGravity = CGVector(dx: direction.x, dy: direction.y)
        
        // Give immediate impulse in new direction
        let impulse = SimpleBallPhysics.baseSpeed * 0.5
        velocity.dx += direction.x * impulse
        velocity.dy += direction.y * impulse
    }
    
    func pause(_ paused: Bool) {
        if paused {
            displayLink?.isPaused = true
        } else {
            resume()
        }
    }
    
    // MARK: - Game Loop
    
    private func setupDisplayLink() {
        displayLink = CADisplayLink(target: self, selector: #selector(update))
        displayLink?.add(to: .main, forMode: .common)
        displayLink?.isPaused = true
    }
    
    private func resume() {
        displayLink?.isPaused = false
    }
    
    @objc private func update() {
        guard isActive else { return }
        
        // Apply gravity acceleration
        let gravityAccel = SimpleBallPhysics.baseSpeed * 0.02 // Small constant acceleration
        velocity.dx += currentGravity.dx * gravityAccel
        velocity.dy += currentGravity.dy * gravityAccel
        
        // Apply damping to prevent infinite acceleration
        velocity.dx *= SimpleBallPhysics.damping
        velocity.dy *= SimpleBallPhysics.damping
        
        // Limit maximum speed
        let maxSpeed = SimpleBallPhysics.baseSpeed * 2
        let currentSpeed = sqrt(velocity.dx * velocity.dx + velocity.dy * velocity.dy)
        if currentSpeed > maxSpeed {
            let scale = maxSpeed / currentSpeed
            velocity.dx *= scale
            velocity.dy *= scale
        }
        
        // Update position
        let deltaTime = 1.0 / 60.0 // Assume 60 FPS
        var newX = actualPosition.x + velocity.dx * deltaTime
        var newY = actualPosition.y + velocity.dy * deltaTime
        
        // Check collisions with level objects
        if let level = currentLevel {
            let ballRect = CGRect(
                x: newX - SimpleBallPhysics.ballRadius,
                y: newY - SimpleBallPhysics.ballRadius,
                width: SimpleBallPhysics.ballRadius * 2,
                height: SimpleBallPhysics.ballRadius * 2
            )
            
            // Check wall collisions
            for wall in level.objects.walls {
                let wallRect = CGRect(
                    x: Double(wall.x * level.grid.tile),
                    y: Double(wall.y * level.grid.tile),
                    width: Double(wall.w * level.grid.tile),
                    height: Double(wall.h * level.grid.tile)
                )
                
                if ballRect.intersects(wallRect) {
                    // Calculate penetration depth from each side
                    let ballCenterX = newX
                    let ballCenterY = newY
                    let wallCenterX = wallRect.midX
                    let wallCenterY = wallRect.midY
                    
                    let dx = ballCenterX - wallCenterX
                    let dy = ballCenterY - wallCenterY
                    
                    // Determine collision side based on penetration
                    let px = (wallRect.width / 2 + SimpleBallPhysics.ballRadius) - abs(dx)
                    let py = (wallRect.height / 2 + SimpleBallPhysics.ballRadius) - abs(dy)
                    
                    if px < py {
                        // Horizontal collision
                        if dx > 0 {
                            newX = wallRect.maxX + SimpleBallPhysics.ballRadius + 1
                        } else {
                            newX = wallRect.minX - SimpleBallPhysics.ballRadius - 1
                        }
                        velocity.dx *= -0.7
                        
                        // Add bounce scale effect
                        targetScale = 0.8
                    } else {
                        // Vertical collision
                        if dy > 0 {
                            newY = wallRect.maxY + SimpleBallPhysics.ballRadius + 1
                        } else {
                            newY = wallRect.minY - SimpleBallPhysics.ballRadius - 1
                        }
                        velocity.dy *= -0.7
                        
                        // Add bounce scale effect
                        targetScale = 0.8
                    }
                    
                    break
                }
            }
            
            // Check spike collisions
            for (index, spike) in level.objects.spikes.enumerated() {
                let spikeCenter = CGPoint(
                    x: Double(spike.x * level.grid.tile + level.grid.tile / 2),
                    y: Double(spike.y * level.grid.tile + level.grid.tile / 2)
                )
                let distance = sqrt(pow(newX - spikeCenter.x, 2) + pow(newY - spikeCenter.y, 2))
                if distance < SimpleBallPhysics.ballRadius + 12 { // 12 is spike radius
                    SoundManager.shared.playSound(.death)
                    SoundManager.shared.playHaptic(.heavy)
                    DispatchQueue.main.async { [weak self] in
                        self?.onDeath?()
                    }
                    return
                }
            }
            
            // Check key collection
            for (index, key) in level.objects.keys.enumerated() {
                let keyId = "\(key.x)-\(key.y)"
                if !collectedKeys.contains(keyId) {
                    let keyCenter = CGPoint(
                        x: Double(key.x * level.grid.tile + level.grid.tile / 2),
                        y: Double(key.y * level.grid.tile + level.grid.tile / 2)
                    )
                    let distance = sqrt(pow(newX - keyCenter.x, 2) + pow(newY - keyCenter.y, 2))
                    if distance < SimpleBallPhysics.ballRadius + 10 { // 10 is key radius
                        collectedKeys.insert(keyId)
                        SoundManager.shared.playSound(.keyCollected)
                        SoundManager.shared.playHaptic(.medium)
                    }
                }
            }
            
            // Check door collisions
            for door in level.objects.doors {
                let doorRect = CGRect(
                    x: Double(door.x * level.grid.tile),
                    y: Double(door.y * level.grid.tile),
                    width: Double(door.w * level.grid.tile),
                    height: Double(door.h * level.grid.tile)
                )
                
                if ballRect.intersects(doorRect) {
                    // Check if we have enough keys
                    if collectedKeys.count >= door.requiredKeys {
                        // Door is open, no collision
                        SoundManager.shared.playSound(.doorOpen)
                    } else {
                        // Door is closed, treat as wall
                        let ballCenterX = newX
                        let ballCenterY = newY
                        let doorCenterX = doorRect.midX
                        let doorCenterY = doorRect.midY
                        
                        let dx = ballCenterX - doorCenterX
                        let dy = ballCenterY - doorCenterY
                        
                        let px = (doorRect.width / 2 + SimpleBallPhysics.ballRadius) - abs(dx)
                        let py = (doorRect.height / 2 + SimpleBallPhysics.ballRadius) - abs(dy)
                        
                        if px < py {
                            if dx > 0 {
                                newX = doorRect.maxX + SimpleBallPhysics.ballRadius + 1
                            } else {
                                newX = doorRect.minX - SimpleBallPhysics.ballRadius - 1
                            }
                            velocity.dx *= -0.7
                            
                            // Add bounce scale effect
                            targetScale = 0.8
                        } else {
                            if dy > 0 {
                                newY = doorRect.maxY + SimpleBallPhysics.ballRadius + 1
                            } else {
                                newY = doorRect.minY - SimpleBallPhysics.ballRadius - 1
                            }
                            velocity.dy *= -0.7
                            
                            // Add bounce scale effect
                            targetScale = 0.8
                        }
                        
                        break
                    }
                }
            }
        }
        
        // Simple bounds checking
        let bounds = CGRect(x: 0, y: 0, width: 576, height: 960) // 12*48, 20*48
        let clampedX = max(SimpleBallPhysics.ballRadius, min(bounds.width - SimpleBallPhysics.ballRadius, newX))
        let clampedY = max(SimpleBallPhysics.ballRadius, min(bounds.height - SimpleBallPhysics.ballRadius, newY))
        
        // Bounce off screen bounds
        if newX != clampedX {
            velocity.dx *= -0.7 // Bounce with energy loss
            targetScale = 0.8 // Add bounce effect
        }
        if newY != clampedY {
            velocity.dy *= -0.7 // Bounce with energy loss
            targetScale = 0.8 // Add bounce effect
        }
        
        // Update actual position (physics position)
        actualPosition = CGPoint(x: clampedX, y: clampedY)
        
        // Update target position for smooth interpolation
        targetPosition = actualPosition
        
        // Calculate rotation based on velocity
        let velocityMagnitude = sqrt(velocity.dx * velocity.dx + velocity.dy * velocity.dy)
        rotationVelocity = velocityMagnitude * SimpleBallPhysics.rotationMultiplier
        targetRotation += rotationVelocity
        
        // Smooth interpolation for visual position
        let smoothX = ballPosition.x + (targetPosition.x - ballPosition.x) * SimpleBallPhysics.smoothingFactor
        let smoothY = ballPosition.y + (targetPosition.y - ballPosition.y) * SimpleBallPhysics.smoothingFactor
        ballPosition = CGPoint(x: smoothX, y: smoothY)
        
        // Smooth interpolation for rotation
        let rotationSmoothing = 0.3
        ballRotation = ballRotation + (targetRotation - ballRotation) * rotationSmoothing
        
        // Smooth interpolation for scale with spring back to 1.0
        let scaleSmoothing = 0.2
        targetScale = targetScale + (1.0 - targetScale) * 0.1 // Spring back to normal size
        ballScale = ballScale + (targetScale - ballScale) * scaleSmoothing
        
        // Check finish using actual position for accuracy
        if let finish = finishPosition {
            let distance = sqrt(pow(actualPosition.x - finish.x, 2) + pow(actualPosition.y - finish.y, 2))
            if distance < 30 {
                SoundManager.shared.playSound(.levelComplete)
                SoundManager.shared.playHaptic(.heavy)
                isActive = false
                displayLink?.isPaused = true
                onFinish?()
            }
        }
    }
    
    // MARK: - State Access
    
    var currentPosition: CGPoint {
        return ballPosition
    }
    
    var currentVelocity: CGVector {
        return velocity
    }
    
    var isMoving: Bool {
        let speed = sqrt(velocity.dx * velocity.dx + velocity.dy * velocity.dy)
        return speed > 5.0
    }
    
    var currentLevelDefinition: LevelDefinition? {
        return currentLevel
    }
}
