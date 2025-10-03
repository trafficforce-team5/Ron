import Foundation
import AVFoundation
import AudioToolbox
import UIKit

class SoundManager {
    static let shared = SoundManager()
    
    private var players: [GameSound: AVAudioPlayer] = [:]
    private var settingsRepo: SettingsRepository?
    
    private init() {
        setupAudioSession()
        prepareAllSounds()
    }
    
    func configure(settingsRepo: SettingsRepository) {
        self.settingsRepo = settingsRepo
    }
    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }
    
    private func prepareAllSounds() {
        // Generate simple tone-based sounds
        for sound in [GameSound.tap, .collision, .keyCollected, .doorOpen, .death, .levelComplete] {
            if let player = createSoundPlayer(for: sound) {
                players[sound] = player
            }
        }
    }
    
    private func createSoundPlayer(for sound: GameSound) -> AVAudioPlayer? {
        // Generate a simple beep sound with different frequencies
        let frequency: Float
        let duration: Float = 0.1
        
        switch sound {
        case .tap:
            frequency = 800
        case .collision:
            frequency = 400
        case .keyCollected:
            frequency = 1200
        case .doorOpen:
            frequency = 600
        case .death:
            frequency = 200
        case .levelComplete:
            frequency = 1500
        }
        
        guard let audioData = generateTone(frequency: frequency, duration: duration) else {
            return nil
        }
        
        do {
            let player = try AVAudioPlayer(data: audioData)
            player.prepareToPlay()
            return player
        } catch {
            print("Failed to create audio player: \(error)")
            return nil
        }
    }
    
    private func generateTone(frequency: Float, duration: Float) -> Data? {
        let sampleRate: Float = 44100
        let samples = Int(duration * sampleRate)
        var data = Data(count: samples * 2)
        
        data.withUnsafeMutableBytes { (ptr: UnsafeMutableRawBufferPointer) in
            guard let baseAddress = ptr.baseAddress else { return }
            let samples = baseAddress.assumingMemoryBound(to: Int16.self)
            
            for i in 0..<Int(duration * sampleRate) {
                let value = sin(2.0 * Float.pi * frequency * Float(i) / sampleRate)
                samples[i] = Int16(value * Float(Int16.max))
            }
        }
        
        // Create WAV header
        return createWavData(pcmData: data, sampleRate: Int(sampleRate))
    }
    
    private func createWavData(pcmData: Data, sampleRate: Int) -> Data? {
        var wavData = Data()
        
        // RIFF header
        wavData.append(contentsOf: "RIFF".utf8)
        var fileSize = UInt32(36 + pcmData.count)
        wavData.append(Data(bytes: &fileSize, count: 4))
        wavData.append(contentsOf: "WAVE".utf8)
        
        // fmt chunk
        wavData.append(contentsOf: "fmt ".utf8)
        var fmtSize = UInt32(16)
        wavData.append(Data(bytes: &fmtSize, count: 4))
        var audioFormat = UInt16(1) // PCM
        wavData.append(Data(bytes: &audioFormat, count: 2))
        var numChannels = UInt16(1) // Mono
        wavData.append(Data(bytes: &numChannels, count: 2))
        var sampleRateValue = UInt32(sampleRate)
        wavData.append(Data(bytes: &sampleRateValue, count: 4))
        var byteRate = UInt32(sampleRate * 2)
        wavData.append(Data(bytes: &byteRate, count: 4))
        var blockAlign = UInt16(2)
        wavData.append(Data(bytes: &blockAlign, count: 2))
        var bitsPerSample = UInt16(16)
        wavData.append(Data(bytes: &bitsPerSample, count: 2))
        
        // data chunk
        wavData.append(contentsOf: "data".utf8)
        var dataSize = UInt32(pcmData.count)
        wavData.append(Data(bytes: &dataSize, count: 4))
        wavData.append(pcmData)
        
        return wavData
    }
    
    func playSound(_ sound: GameSound) {
        guard let settingsRepo = settingsRepo else { return }
        
        do {
            let settings = try settingsRepo.loadSettings()
            let volume = settings.sfxVolume
            
            if volume > 0, let player = players[sound] {
                player.volume = volume
                player.currentTime = 0
                player.play()
            }
        } catch {
            print("Failed to load settings for sound: \(error)")
        }
    }
    
    func playSound(_ sound: GameSound, volume: Float) {
        if volume > 0, let player = players[sound] {
            player.volume = volume
            player.currentTime = 0
            player.play()
        }
    }
    
    func playHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard let settingsRepo = settingsRepo else { return }
        
        do {
            let settings = try settingsRepo.loadSettings()
            if settings.hapticsEnabled {
                let generator = UIImpactFeedbackGenerator(style: style)
                generator.impactOccurred()
            }
        } catch {
            print("Failed to load settings for haptic: \(error)")
        }
    }
}

enum GameSound {
    case tap
    case collision
    case keyCollected
    case doorOpen
    case death
    case levelComplete
}

