import Foundation

/// A session queue. Stored playlist order and highlight times never change.
struct PlaybackOrder {
    private(set) var isShuffled = false
    private(set) var trackIDs: [UUID] = []
    private var cursor: Int?
    private var songIDs: [UUID: String] = [:]
    private var savedIDs: [UUID] = []
    private var naturalFinishes = 0

    var currentID: UUID? { adjacentID(offset: 0) }
    var nextID: UUID? { adjacentID(offset: 1) }
    var previousID: UUID? { adjacentID(offset: -1) }

    mutating func start(
        trackIDs ids: [UUID],
        selectedID: UUID? = nil,
        songIDs: [UUID: String] = [:],
        avoiding lastSongID: String? = nil,
        shuffle: ([UUID]) -> [UUID] = { $0.shuffled() }
    ) {
        savedIDs = unique(ids)
        self.songIDs = songIDs
        naturalFinishes = 0
        trackIDs = isShuffled ? shuffledCycle(shuffle(savedIDs)) : savedIDs
        if let selectedID, let index = trackIDs.firstIndex(of: selectedID) {
            // A row tap or a widget selection takes precedence over random start.
            if isShuffled {
                if trackIDs.count == Set(trackIDs.map { songKey($0) }).count {
                    trackIDs.remove(at: index)
                    trackIDs.insert(selectedID, at: 0)
                } else {
                    rotate(to: index)
                }
                cursor = 0
            } else {
                cursor = index
            }
        } else {
            if isShuffled, let lastSongID,
               let index = trackIDs.firstIndex(where: { songKey($0) != lastSongID }) {
                rotate(to: index)
            }
            cursor = trackIDs.indices.first
        }
    }

    mutating func setShuffleEnabled(
        _ enabled: Bool,
        trackIDs ids: [UUID],
        songIDs: [UUID: String] = [:],
        shuffle: ([UUID]) -> [UUID] = { $0.shuffled() }
    ) {
        synchronize(with: ids, songIDs: songIDs)
        guard enabled != isShuffled else { return }
        let playing = currentID
        isShuffled = enabled
        start(trackIDs: ids, selectedID: playing, songIDs: songIDs, shuffle: shuffle)
        if playing == nil { cursor = nil }
    }

    mutating func synchronize(with ids: [UUID], songIDs: [UUID: String] = [:]) {
        guard ids != savedIDs || self.songIDs != songIDs else { return }
        let playing = currentID
        let available = unique(ids)
        let availableSet = Set(available)
        self.songIDs = songIDs
        savedIDs = available
        let kept = unique(trackIDs.filter { availableSet.contains($0) })
        let queued = Set(kept)
        let newOrder = isShuffled
            ? shuffledCycle(kept + available.filter { !queued.contains($0) })
            : available
        if newOrder != trackIDs {
            naturalFinishes = 0
            trackIDs = newOrder
            cursor = playing.flatMap { trackIDs.firstIndex(of: $0) }
        }
    }

    /// Only one whole uninterrupted circuit counts. Manual skips, errors, or
    /// a changed queue reset progress. Pausing and resuming keep the same cursor.
    mutating func finishCurrentTrack() -> Bool {
        guard currentID != nil else { return false }
        naturalFinishes += 1
        move(by: 1)
        guard naturalFinishes >= trackIDs.count else { return false }
        naturalFinishes = 0
        return savedIDs.count >= 2
    }

    @discardableResult
    mutating func next() -> UUID? {
        naturalFinishes = 0
        move(by: 1)
        return currentID
    }

    @discardableResult
    mutating func previous() -> UUID? {
        naturalFinishes = 0
        move(by: -1)
        return currentID
    }

    /// A failed cue between two highlights of the same song must not make
    /// them consecutive. Bound the search even if the entire catalog fails.
    mutating func skipUnavailable(_ failed: Set<UUID>, after lastSongID: String?) {
        naturalFinishes = 0
        var fallback: Int?
        for offset in 1..<(trackIDs.count + 1) {
            guard let index = adjacentIndex(offset: offset) else { break }
            let id = trackIDs[index]
            guard !failed.contains(id) else { continue }
            if !isShuffled || songKey(id) != lastSongID {
                cursor = index
                return
            }
            if fallback == nil { fallback = index }
        }
        cursor = fallback
    }

    mutating func stop() {
        trackIDs = []
        cursor = nil
        savedIDs = []
        songIDs = [:]
        naturalFinishes = 0
    }

    private func adjacentIndex(offset: Int) -> Int? {
        guard let cursor, !trackIDs.isEmpty else { return nil }
        return (cursor + offset + trackIDs.count) % trackIDs.count
    }

    private func adjacentID(offset: Int) -> UUID? {
        guard let index = adjacentIndex(offset: offset) else { return nil }
        return trackIDs[index]
    }

    private mutating func move(by offset: Int) {
        cursor = adjacentIndex(offset: offset)
    }

    private mutating func rotate(to index: Int) {
        guard index != 0 else { return }
        trackIDs = Array(trackIDs[index...]) + Array(trackIDs[..<index])
    }

    private func songKey(_ id: UUID) -> String {
        guard let key = songIDs[id], !key.isEmpty else { return id.uuidString }
        return key
    }

    /// Two different highlight rows can refer to one Apple Music recording.
    /// Space equal recordings around the circle, including the end/start seam.
    private func shuffledCycle(_ ids: [UUID]) -> [UUID] {
        let groups = Dictionary(grouping: ids, by: { songKey($0) })
        guard groups.count > 1, groups.count < ids.count else { return ids }
        var seen: Set<String> = []
        let buckets = ids.map { songKey($0) }.filter { seen.insert($0).inserted }
            .compactMap { groups[$0] }.sorted { $0.count > $1.count }
        let majority = buckets[0]
        if majority.count * 2 > ids.count {
            // A closed cycle without repeats is impossible at the original
            // length. Reuse the minimum number of other cues as separators.
            let others = buckets.dropFirst().flatMap { $0 }
            return majority.enumerated().flatMap { index, id in
                [id, others[index % others.count]]
            }
        }
        var result = ids
        var position = 0
        for bucket in buckets {
            for id in bucket {
                result[position] = id
                position += 2
                if position >= ids.count { position = 1 }
            }
        }
        return result
    }

    private func unique(_ ids: [UUID]) -> [UUID] {
        var seen: Set<UUID> = []
        return ids.filter { seen.insert($0).inserted }
    }
}
