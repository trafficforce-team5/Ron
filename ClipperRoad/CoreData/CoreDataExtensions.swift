import Foundation
import CoreData

// MARK: - PlayerProgressEntity Extensions

extension PlayerProgressEntity {
    func toModel() -> PlayerProgressModel {
        return PlayerProgressModel(
            id: self.id ?? UUID(),
            lastLevelId: self.lastLevelId ?? "W1-L01",
            world1Completion: Int(self.world1Completion),
            world2Completion: Int(self.world2Completion),
            world3Completion: Int(self.world3Completion),
            world4Completion: Int(self.world4Completion),
            createdAt: self.createdAt ?? Date(),
            updatedAt: self.updatedAt ?? Date()
        )
    }
}

// MARK: - LevelResultEntity Extensions

extension LevelResultEntity {
    func toModel() -> LevelResultModel {
        return LevelResultModel(
            levelId: self.levelId ?? "",
            bestMoves: Int(self.bestMoves),
            bestTimeMs: Int(self.bestTimeMs),
            deaths: Int(self.deaths),
            rank: RankType(rawValue: Int(self.rank)) ?? .none,
            completedAt: self.completedAt ?? Date()
        )
    }
}

// MARK: - GameSettingsEntity Extensions

extension GameSettingsEntity {
    func toModel() -> GameSettingsModel {
        return GameSettingsModel(
            id: self.id ?? UUID(),
            sfxVolume: self.sfxVolume,
            hapticsEnabled: self.hapticsEnabled,
            zoneArrowsEnabled: self.zoneArrowsEnabled,
            inputDebounceMs: Int(self.inputDebounceMs),
            createdAt: self.createdAt ?? Date(),
            updatedAt: self.updatedAt ?? Date()
        )
    }
}
