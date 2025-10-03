# ClipperRoad: Of Line

A gravity-based puzzle game for iOS 16+ built with SwiftUI following MVVM architecture.

## Features

### 🎮 Game Mechanics
- **Unique Control System**: Tap screen quadrants to change gravity direction
- **Deterministic Physics**: Fair and predictable ball physics at 60 FPS
- **4 Worlds**: 15 levels each with increasing complexity
- **Game Objects**: Platforms, portals, keys, doors, spikes, and finish zones

### 🎨 Visual Design
- **RAL Color Scheme**: Professional color palette with gradients
- **Modern UI**: Clean SwiftUI interface optimized for iPhone SE and larger
- **Accessibility**: Color-blind friendly with shape/icon duplicates
- **Haptic Feedback**: Subtle haptics for better game feel

### 📊 Progress System
- **Ranking System**: Bronze, Silver, Gold based on moves and time
- **Statistics**: Track performance with charts and analytics
- **Local Storage**: CoreData for offline progress saving
- **Level Unlocking**: Progressive unlock system

### 🏗️ Architecture
- **MVVM Pattern**: Clean separation of concerns
- **Repository Pattern**: Data access abstraction
- **Use Cases**: Business logic encapsulation
- **Dependency Injection**: Centralized dependency management

## Technical Stack

- **Language**: Swift 5.9+
- **UI Framework**: SwiftUI
- **Minimum iOS**: 16.0
- **Data Storage**: CoreData
- **Level Configuration**: JSON files
- **Audio**: AVFoundation + AudioToolbox
- **Haptics**: CoreHaptics + UIFeedbackGenerator

## Project Structure

```
ClipperRoad/
├── Models/             # Data models and entities
├── Repositories/       # Data access layer
├── UseCases/          # Business logic
├── ViewModels/        # MVVM view models
├── Views/             # SwiftUI views
├── GameCore/          # Physics and game logic
├── Design/            # Color tokens and styling
├── CoreData/          # CoreData entities
├── Levels.bundle/     # JSON level definitions
└── Assets.xcassets/   # App assets
```

## Key Components

### Game Physics
- **BallPhysicsEngine**: Deterministic physics simulation
- **Collision Detection**: Pixel-perfect collision system
- **Platform Movement**: Linear and pendulum animations
- **Portal System**: Momentum-preserving teleportation

### Level System
- **JSON Configuration**: Flexible level definition format
- **4 Worlds**: Tutorial, Platforms, Portals, Combined challenges
- **Progressive Difficulty**: Carefully designed difficulty curve

### UI/UX
- **One-Tap Clarity**: Immediate visual feedback
- **Fair Physics**: Transparent and predictable mechanics  
- **Calm Motion**: Smooth animations with consistent timing
- **Thumb-First**: Mobile-optimized touch targets

## Color Palette

- **Background**: RAL 5015 Sky Blue → RAL 5012 Light Blue gradient
- **Accent**: RAL 1026 Luminous Yellow (portals, keys, finish)
- **Primary**: RAL 3020 Traffic Red (buttons, UI elements)
- **Text**: White on colored backgrounds for maximum contrast

## Building

1. Open `ClipperRoad.xcodeproj` in Xcode 15+
2. Select iOS Simulator (iPhone 15 or similar)
3. Build and run (⌘+R)

## Game Rules

1. **Objective**: Guide the ball to the finish zone
2. **Controls**: Tap screen quadrants to change gravity
3. **Obstacles**: Avoid red spikes
4. **Collectibles**: Gather yellow keys to open doors
5. **Portals**: Yellow rings teleport the ball
6. **Scoring**: Fewer moves and less time = better rank

## License

Created as a technical demonstration following detailed specifications.