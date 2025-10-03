import Foundation
import CoreGraphics

// MARK: - Physics Constants

struct PhysicsConstants {
    static let gravity: Double = 200.0 // pt/s² - increased for more momentum
    static let maxVelocity: Double = 300.0 // pt/s - higher velocity cap
    static let ballRadius: Double = 24.0 // pt
    static let ballMass: Double = 1.0
    static let bounceCoefficient: Double = 0.25
    static let rollingFriction: Double = 0.01 // Much reduced friction
    static let staticFriction: Double = 0.1
    static let fixedTimeStep: Double = 1.0 / 60.0 // 60 FPS
    static let maxSubsteps: Int = 2
    static let stuckThreshold: Double = 0.05
    static let stuckTimeLimit: Double = 2.0 / 60.0 // 2 frames
}

// MARK: - Physics Engine

class BallPhysicsEngine {
    
    private var accumulator: Double = 0.0
    private var stuckTimer: Double = 0.0
    private var lastPosition: BallPosition = BallPosition(x: 0, y: 0)
    
    func update(
        context: inout LevelRuntimeContext,
        deltaTime: Double,
        currentTime: Double
    ) {
        accumulator += deltaTime
        
        while accumulator >= PhysicsConstants.fixedTimeStep {
            performPhysicsStep(
                context: &context,
                timeStep: PhysicsConstants.fixedTimeStep,
                currentTime: currentTime
            )
            accumulator -= PhysicsConstants.fixedTimeStep
        }
        
        // Handle stuck detection
        let distanceMoved = distance(
            from: lastPosition,
            to: context.currentBallPosition
        )
        
        if distanceMoved < PhysicsConstants.stuckThreshold {
            stuckTimer += deltaTime
            if stuckTimer > PhysicsConstants.stuckTimeLimit {
                applyAntiStuckForce(context: &context)
                stuckTimer = 0.0
            }
        } else {
            stuckTimer = 0.0
        }
        
        lastPosition = context.currentBallPosition
    }
    
    private func performPhysicsStep(
        context: inout LevelRuntimeContext,
        timeStep: Double,
        currentTime: Double
    ) {
        // Apply gravity
        let gravityForce = VelocityVector(
            x: context.currentGravity.x * PhysicsConstants.gravity * timeStep,
            y: context.currentGravity.y * PhysicsConstants.gravity * timeStep
        )
        
        // Apply gravity force
        context.currentVelocity.x += gravityForce.x
        context.currentVelocity.y += gravityForce.y
        
        // Cap velocity to prevent too fast movement
        let velocityMagnitude = sqrt(context.currentVelocity.x * context.currentVelocity.x + context.currentVelocity.y * context.currentVelocity.y)
        if velocityMagnitude > PhysicsConstants.maxVelocity {
            let scale = PhysicsConstants.maxVelocity / velocityMagnitude
            context.currentVelocity.x *= scale
            context.currentVelocity.y *= scale
        }
        
        // Debug every 60 frames (1 second)
        if Int(currentTime * 60) % 60 == 0 {
            print("Physics step - Gravity: (\(context.currentGravity.x), \(context.currentGravity.y))")
            print("Velocity: (\(context.currentVelocity.x), \(context.currentVelocity.y))")
            print("Position: (\(context.currentBallPosition.x), \(context.currentBallPosition.y))")
        }
        
        // Update platform positions
        updatePlatforms(context: &context, currentTime: currentTime)
        
        // Predict new position
        var newPosition = context.currentBallPosition
        newPosition.apply(velocity: context.currentVelocity, deltaTime: timeStep)
        
        // Handle collisions
        let collision = checkCollisions(
            newPosition: newPosition,
            context: context
        )
        
        if let collision = collision {
            handleCollision(
                collision: collision,
                context: &context,
                timeStep: timeStep
            )
        } else {
            context.currentBallPosition = newPosition
        }
        
        // Apply friction
        applyFriction(context: &context, timeStep: timeStep)
        
        // Prevent getting stuck - if velocity is very low, give a strong push in gravity direction
        if context.currentVelocity.magnitude < 20.0 && (abs(context.currentGravity.x) > 0 || abs(context.currentGravity.y) > 0) {
            let pushForce = 50.0 // Stronger push
            context.currentVelocity.x += context.currentGravity.x * pushForce
            context.currentVelocity.y += context.currentGravity.y * pushForce
            print("Applied anti-stuck push: velocity now (\(context.currentVelocity.x), \(context.currentVelocity.y))")
        }
        
        // Check for collectibles and triggers
        checkCollectibles(context: &context)
        checkPortals(context: &context)
    }
    
    private func updatePlatforms(context: inout LevelRuntimeContext, currentTime: Double) {
        for (index, platform) in context.definition.objects.platforms.enumerated() {
            let platformId = "platform_\(index)"
            
            switch platform.type {
            case "linear":
                updateLinearPlatform(
                    platform: platform,
                    platformId: platformId,
                    context: &context,
                    currentTime: currentTime
                )
            case "pendulum":
                updatePendulumPlatform(
                    platform: platform,
                    platformId: platformId,
                    context: &context,
                    currentTime: currentTime
                )
            default:
                break
            }
        }
    }
    
    private func updateLinearPlatform(
        platform: PlatformObject,
        platformId: String,
        context: inout LevelRuntimeContext,
        currentTime: Double
    ) {
        guard let from = platform.from,
              let to = platform.to,
              let speed = platform.speed else { return }
        
        let distance = sqrt(
            pow(Double(to.x - from.x), 2) + pow(Double(to.y - from.y), 2)
        )
        let duration = distance / speed
        
        let progress = fmod(currentTime, duration * 2) / duration
        let normalizedProgress = progress <= 1.0 ? progress : 2.0 - progress
        
        let currentX = Double(from.x) + Double(to.x - from.x) * normalizedProgress
        let currentY = Double(from.y) + Double(to.y - from.y) * normalizedProgress
        
        context.activePlatforms[platformId] = PlatformState(
            currentPosition: Position(x: Int(currentX), y: Int(currentY)),
            direction: progress <= 1.0 ? 1 : -1,
            timeOffset: currentTime
        )
    }
    
    private func updatePendulumPlatform(
        platform: PlatformObject,
        platformId: String,
        context: inout LevelRuntimeContext,
        currentTime: Double
    ) {
        guard let center = platform.center,
              let amp = platform.amp,
              let period = platform.period else { return }
        
        let angle = sin(currentTime * 2 * .pi / period) * amp
        let currentX = Double(center.x) + cos(angle) * amp
        let currentY = Double(center.y) + sin(angle) * amp
        
        context.activePlatforms[platformId] = PlatformState(
            currentPosition: Position(x: Int(currentX), y: Int(currentY)),
            direction: cos(currentTime * 2 * .pi / period) > 0 ? 1 : -1,
            timeOffset: currentTime
        )
    }
    
    private func checkCollisions(
        newPosition: BallPosition,
        context: LevelRuntimeContext
    ) -> CollisionInfo? {
        let ballRect = CGRect(
            x: newPosition.x - PhysicsConstants.ballRadius,
            y: newPosition.y - PhysicsConstants.ballRadius,
            width: PhysicsConstants.ballRadius * 2,
            height: PhysicsConstants.ballRadius * 2
        )
        
        // Check wall collisions
        for wall in context.definition.objects.walls {
            let wallRect = CGRect(
                x: Double(wall.x * context.definition.grid.tile),
                y: Double(wall.y * context.definition.grid.tile),
                width: Double(wall.w * context.definition.grid.tile),
                height: Double(wall.h * context.definition.grid.tile)
            )
            
            if ballRect.intersects(wallRect) {
                return CollisionInfo(
                    type: .wall,
                    normal: calculateCollisionNormal(ballRect: ballRect, objectRect: wallRect),
                    position: newPosition
                )
            }
        }
        
        // Check platform collisions
        for (platformId, platformState) in context.activePlatforms {
            let platformRect = CGRect(
                x: Double(platformState.currentPosition.x * context.definition.grid.tile),
                y: Double(platformState.currentPosition.y * context.definition.grid.tile),
                width: Double(context.definition.grid.tile),
                height: Double(context.definition.grid.tile)
            )
            
            if ballRect.intersects(platformRect) {
                return CollisionInfo(
                    type: .platform,
                    normal: calculateCollisionNormal(ballRect: ballRect, objectRect: platformRect),
                    position: newPosition,
                    platformId: platformId
                )
            }
        }
        
        // Check spike collisions
        for spike in context.definition.objects.spikes {
            let spikeRect = CGRect(
                x: Double(spike.x * context.definition.grid.tile),
                y: Double(spike.y * context.definition.grid.tile),
                width: Double(context.definition.grid.tile),
                height: Double(context.definition.grid.tile)
            )
            
            if ballRect.intersects(spikeRect) {
                return CollisionInfo(
                    type: .spike,
                    normal: CGVector(dx: 0, dy: -1),
                    position: newPosition
                )
            }
        }
        
        return nil
    }
    
    private func handleCollision(
        collision: CollisionInfo,
        context: inout LevelRuntimeContext,
        timeStep: Double
    ) {
        switch collision.type {
        case .wall, .platform:
            // Reflect velocity based on surface normal
            let dotProduct = context.currentVelocity.x * Double(collision.normal.dx) +
                           context.currentVelocity.y * Double(collision.normal.dy)
            
            context.currentVelocity.x -= 2 * dotProduct * Double(collision.normal.dx) * PhysicsConstants.bounceCoefficient
            context.currentVelocity.y -= 2 * dotProduct * Double(collision.normal.dy) * PhysicsConstants.bounceCoefficient
            
            // Move ball out of collision
            context.currentBallPosition.x -= Double(collision.normal.dx) * PhysicsConstants.ballRadius * 0.1
            context.currentBallPosition.y -= Double(collision.normal.dy) * PhysicsConstants.ballRadius * 0.1
            
        case .spike:
            // Trigger death - handled by game controller
            break
        }
    }
    
    private func applyFriction(context: inout LevelRuntimeContext, timeStep: Double) {
        let frictionFactor = 1.0 - (PhysicsConstants.rollingFriction * timeStep)
        context.currentVelocity.scale(by: frictionFactor)
        
        // Debug friction application
        if Int(context.currentVelocity.magnitude) != Int(context.currentVelocity.magnitude * frictionFactor) {
            print("Friction applied: factor=\(frictionFactor), new velocity magnitude=\(context.currentVelocity.magnitude)")
        }
    }
    
    private func checkCollectibles(context: inout LevelRuntimeContext) {
        let ballCenter = context.currentBallPosition
        
        // Check keys
        for (index, key) in context.definition.objects.keys.enumerated() {
            let keyId = "key_\(index)"
            if context.collectedKeys.contains(keyId) { continue }
            
            let keyCenter = CGPoint(
                x: Double(key.x * context.definition.grid.tile + context.definition.grid.tile / 2),
                y: Double(key.y * context.definition.grid.tile + context.definition.grid.tile / 2)
            )
            
            let distance = sqrt(
                pow(ballCenter.x - keyCenter.x, 2) + pow(ballCenter.y - keyCenter.y, 2)
            )
            
            if distance < PhysicsConstants.ballRadius + 12 {
                context.collectedKeys.insert(keyId)
                updateDoorStates(context: &context)
            }
        }
    }
    
    private func checkPortals(context: inout LevelRuntimeContext) {
        let ballCenter = context.currentBallPosition
        
        for portal in context.definition.objects.portals {
            let portalACenter = CGPoint(
                x: Double(portal.a.x * context.definition.grid.tile + context.definition.grid.tile / 2),
                y: Double(portal.a.y * context.definition.grid.tile + context.definition.grid.tile / 2)
            )
            
            let portalBCenter = CGPoint(
                x: Double(portal.b.x * context.definition.grid.tile + context.definition.grid.tile / 2),
                y: Double(portal.b.y * context.definition.grid.tile + context.definition.grid.tile / 2)
            )
            
            let distanceA = sqrt(
                pow(ballCenter.x - portalACenter.x, 2) + pow(ballCenter.y - portalACenter.y, 2)
            )
            
            let distanceB = sqrt(
                pow(ballCenter.x - portalBCenter.x, 2) + pow(ballCenter.y - portalBCenter.y, 2)
            )
            
            if distanceA < PhysicsConstants.ballRadius + 12 {
                context.currentBallPosition = BallPosition(x: portalBCenter.x, y: portalBCenter.y)
            } else if distanceB < PhysicsConstants.ballRadius + 12 {
                context.currentBallPosition = BallPosition(x: portalACenter.x, y: portalACenter.y)
            }
        }
    }
    
    private func updateDoorStates(context: inout LevelRuntimeContext) {
        for (index, door) in context.definition.objects.doors.enumerated() {
            let doorId = "door_\(index)"
            let keysNeeded = door.requiredKeys
            let keysCollected = context.collectedKeys.count
            
            if keysCollected >= keysNeeded {
                context.openDoors.insert(doorId)
            }
        }
    }
    
    private func applyAntiStuckForce(context: inout LevelRuntimeContext) {
        // Apply small random force to unstuck the ball
        let randomAngle = Double.random(in: 0...(2 * .pi))
        let forceX = cos(randomAngle) * PhysicsConstants.stuckThreshold * 10
        let forceY = sin(randomAngle) * PhysicsConstants.stuckThreshold * 10
        
        context.currentVelocity.x += forceX
        context.currentVelocity.y += forceY
    }
    
    private func calculateCollisionNormal(ballRect: CGRect, objectRect: CGRect) -> CGVector {
        let ballCenter = CGPoint(x: ballRect.midX, y: ballRect.midY)
        let objectCenter = CGPoint(x: objectRect.midX, y: objectRect.midY)
        
        let dx = ballCenter.x - objectCenter.x
        let dy = ballCenter.y - objectCenter.y
        let distance = sqrt(dx * dx + dy * dy)
        
        if distance > 0 {
            return CGVector(dx: dx / distance, dy: dy / distance)
        } else {
            return CGVector(dx: 0, dy: -1)
        }
    }
    
    private func distance(from: BallPosition, to: BallPosition) -> Double {
        let dx = to.x - from.x
        let dy = to.y - from.y
        return sqrt(dx * dx + dy * dy)
    }
}

// MARK: - Collision Info

struct CollisionInfo {
    enum CollisionType {
        case wall
        case platform
        case spike
    }
    
    let type: CollisionType
    let normal: CGVector
    let position: BallPosition
    let platformId: String?
    
    init(type: CollisionType, normal: CGVector, position: BallPosition, platformId: String? = nil) {
        self.type = type
        self.normal = normal
        self.position = position
        self.platformId = platformId
    }
}
