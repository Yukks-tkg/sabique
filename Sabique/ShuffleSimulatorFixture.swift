#if DEBUG && targetEnvironment(simulator)
import Foundation
import SwiftUI

/// Local-only UI test data. No catalog lookup, audio playback, or persistent writes.
enum ShuffleSimulatorFixture {
    static let enabled = ProcessInfo.processInfo.arguments.contains("-SabiqueShuffleUITest")

    static let playlist: Playlist = {
        let list = Playlist(name: "Shuffle test")
        list.tracks = ["Alpha", "Bravo", "Charlie"].enumerated().map { offset, title in
            TrackInPlaylist(appleMusicSongId: "test-\(offset)", title: title, artist: "Fixture",
                            orderIndex: offset, chorusStartSeconds: 5, chorusEndSeconds: 15)
        }
        return list
    }()
}
#endif
