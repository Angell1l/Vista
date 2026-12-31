import AVFoundation
import AppKit

@main struct Check {
  @MainActor static func main() async throws {
    let root = URL(fileURLWithPath: fm.currentDirectoryPath)
    let art = root.appendingPathComponent(".build/Vista.app/Contents/Resources/Art")
    let urls = files(art)
    precondition(
      Set(urls.map(\.lastPathComponent))
        == Set(files(root.appendingPathComponent("Art")).map(\.lastPathComponent)))
    let walls = urls.map { url in
      let parts = url.deletingPathExtension().lastPathComponent.components(separatedBy: "_")
      return Wall(url, parts.count == 1 ? "Motion" : parts[0], parts.last)
    }
    precondition(walls.count == 33 && walls.filter(\.movie).count == 2)
    precondition(Set(walls.map(\.id)).count == walls.count)
    precondition(Chart.rank(walls, counts: [:]).map(\.id) == Chart.picks)
    let ranked = Chart.rank(walls, counts: ["Type/Balance": 12, "Type/Drive": 2])
    precondition(ranked.count == 10 && ranked.first?.id == "Type/Balance")
    for w in walls {
      let result = await thumbnail(w, 420)
      precondition(result != nil, w.name)
      if w.movie {
        let playable = try await AVURLAsset(url: w.url).load(.isPlayable)
        precondition(playable)
      }
    }
    print("Verified the public catalog, ranking, thumbnails and live loops.")
  }
}
