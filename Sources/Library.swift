import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

let fm = FileManager.default
let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
let libraryURL = support.appendingPathComponent("Vista/Library")
let imports = support.appendingPathComponent("Vista/Imports")
let prefs = UserDefaults.standard
func files(_ folder: URL) -> [URL] {
  (try? fm.contentsOfDirectory(
    at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
}
struct Wall: Identifiable, Equatable {
  let name: String, source: String, url: URL, ready: Bool, kind: String
  var id: String { source + "/" + name }
  var movie: Bool { ready && kind == "Live" }
  var detail: String {
    if movie { return "Live" }
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
      let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any],
      let width = props[kCGImagePropertyPixelWidth as String] as? Int,
      let height = props[kCGImagePropertyPixelHeight as String] as? Int
    else { return source }
    return "\(width) × \(height)"
  }
  init(
    _ u: URL, _ s: String, _ title: String? = nil, _ available: Bool = true, _ type: String? = nil
  ) {
    name = title ?? u.deletingPathExtension().lastPathComponent
    source = s
    url = u
    ready = available
    kind =
      type
      ?? (UTType(filenameExtension: u.pathExtension)?.conforms(to: .movie) == true
        ? "Live" : "Still")
  }
}
class LoopView: NSView {
  let player = AVQueuePlayer()
  var loop: AVPlayerLooper?
  init(_ url: URL) {
    super.init(frame: .zero)
    let video = AVPlayerLayer(player: player)
    video.videoGravity = .resizeAspectFill
    wantsLayer = true
    layer = video
    player.isMuted = true
    loop = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    player.play()
  }
  required init?(coder: NSCoder) { fatalError() }
  deinit { player.pause() }
}
struct Film: NSViewRepresentable {
  let url: URL
  func makeNSView(context: Context) -> LoopView { LoopView(url) }
  func updateNSView(_ view: LoopView, context: Context) {}
}
class Desktop: NSWindow { override var canBecomeKey: Bool { false } }
@MainActor class Library: ObservableObject {
  @Published var items = [Wall]()
  @Published var saved = Set(prefs.stringArray(forKey: "saved") ?? [])
  @Published private(set) var counts =
    prefs.dictionary(forKey: "manualChanges") as? [String: Int] ?? [:]
  var chart: [Wall] { Chart.rank(items, counts: counts) }
  @Published var message = ""
  @Published var applied: Wall?
  @Published var applying = ""
  private var notice = UUID()
  func request(_ wall: Wall) {
    guard applying.isEmpty else { return }
    applying = wall.id
    Task {
      try? await Task.sleep(for: .milliseconds(180))
      let different = current != wall.id
      await apply(wall)
      if different && applied?.id == wall.id {
        counts[wall.id, default: 0] += 1
        prefs.set(counts, forKey: "manualChanges")
      }
      applying = ""
    }
  }
  @Published var live = false
  @Published var interval = prefs.integer(forKey: "minutes")
  var windows = [NSWindow]()
  var timer: Timer?
  @Published var current = ""
  init() {
    reload()
    schedule()
  }
  func reload() {
    let bundled = files(Bundle.main.resourceURL!.appendingPathComponent("Art"))
    let extra = files(support.appendingPathComponent("Vista/Collections"))
    var seen = Set<String>()
    var all = (bundled + extra).compactMap { url -> Wall? in
      let pair = url.deletingPathExtension().lastPathComponent.split(separator: "_", maxSplits: 1)
        .map(String.init)
      guard ["png", "jpg", "jpeg", "heic", "mp4", "mov"].contains(url.pathExtension.lowercased())
      else { return nil }
      let wall = Wall(url, pair.count > 1 ? pair[0] : "Motion", pair.last)
      return seen.insert(wall.id).inserted ? wall : nil
    }
    all += files(libraryURL).map { Wall($0, "Personal") }
    all += files(imports).map { Wall($0, "Imported") }
    all += files(support.appendingPathComponent("Vista/Posters")).map { Wall($0, "Type") }
    let priority = Chart.picks
    var ids = Set<String>()
    all = all.map { w in
      if ids.insert(w.id).inserted { return w }
      var n = 2
      while !ids.insert(w.id + " (\(n))").inserted { n += 1 }
      return Wall(w.url, w.source, w.name + " (\(n))")
    }
    items = all.sorted {
      let a = priority.firstIndex(of: $0.id) ?? 100
      let b = priority.firstIndex(of: $1.id) ?? 100
      return a == b ? $0.name < $1.name : a < b
    }
    let posters = [
      "Quiet Money", "Outrun", "The Arena", "Buy Back Your Time", "Latitude", "Practice",
      "The Long Game", "Night Shift", "First Place", "Equity", "Service", "Wall Street", "Sparring",
      "The Price", "Floodlights", "Walkout", "Cruising Altitude", "Ownership", "Training Day",
      "One More Round", "Pace", "Baseline",
    ]
    let shots = items.filter { $0.source == "Larp" && !posters.contains($0.name) }
    let captions = posters.compactMap { n in items.first { $0.source == "Larp" && $0.name == n } }
    var mixed = [Wall]()
    var photo = 0
    for (i, wall) in captions.enumerated() {
      mixed.append(wall)
      let target = (i + 1) * shots.count / captions.count
      mixed.append(contentsOf: shots[photo..<target])
      photo = target
    }
    if !mixed.isEmpty {
      var iter = mixed.makeIterator()
      items = items.map { $0.source == "Larp" ? iter.next() ?? $0 : $0 }
    }
    refreshCurrent()
  }
  func refreshCurrent() {
    guard !live, let screen = NSScreen.screens.first,
      let url = NSWorkspace.shared.desktopImageURL(for: screen)
    else { return }
    current = items.first { $0.url == url }?.id ?? ""
  }
  func favorite(_ w: Wall) {
    if !saved.insert(w.id).inserted { saved.remove(w.id) }
    prefs.set(Array(saved), forKey: "saved")
  }
  func add() -> Bool {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.jpeg, .png, .heic, .tiff, .mpeg4Movie, .quickTimeMovie]
    panel.allowsMultipleSelection = true
    guard panel.runModal() == .OK else { return false }
    do {
      try fm.createDirectory(at: imports, withIntermediateDirectories: true)
      for url in panel.urls {
        var target = imports.appendingPathComponent(url.lastPathComponent)
        var i = 1
        while fm.fileExists(atPath: target.path) {
          i += 1
          target = imports.appendingPathComponent(
            url.deletingPathExtension().lastPathComponent + " \(i)." + url.pathExtension)
        }
        try fm.copyItem(at: url, to: target)
      }
    } catch { message = error.localizedDescription }
    reload()
    return true
  }
  func stop() {
    for w in windows {
      w.orderOut(nil)
      w.contentView = nil
    }
    windows = []
    live = false
    refreshCurrent()
  }
  func apply(_ wall: Wall) async {
    message = ""
    applied = nil
    guard wall.ready, fm.fileExists(atPath: wall.url.path) else {
      message = "File unavailable. Refresh the library."
      return
    }
    do {
      if wall.movie {
        guard try await AVURLAsset(url: wall.url).load(.isPlayable) else {
          message = "This movie cannot be played."
          return
        }
        stop()
        for screen in NSScreen.screens {
          let w = Desktop(
            contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
          w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
          w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
          w.ignoresMouseEvents = true
          w.hasShadow = false
          w.contentView = LoopView(wall.url)
          w.orderFrontRegardless()
          windows.append(w)
        }
        live = true
      } else {
        for screen in NSScreen.screens {
          try NSWorkspace.shared.setDesktopImageURL(
            wall.url, for: screen,
            options: NSWorkspace.shared.desktopImageOptions(for: screen) ?? [:])
        }
        stop()
      }
      current = wall.id
      let token = UUID()
      notice = token
      withAnimation(.spring(duration: 0.46, bounce: 0.2)) { applied = wall }
      Task {
        try? await Task.sleep(for: .milliseconds(2600))
        if token == notice { withAnimation(.smooth) { applied = nil } }
      }
      if !wall.movie {
        Task { @MainActor [weak self] in
          for delay in [2, 6, 12] {
            try? await Task.sleep(for: .seconds(delay))
            guard let self, self.current == wall.id, !self.live else { return }
            if NSScreen.screens.contains(where: {
              NSWorkspace.shared.desktopImageURL(for: $0)?.standardizedFileURL
                != wall.url.standardizedFileURL
            }) {
              self.applied = nil
              self.refreshCurrent()
              self.message =
                "Wallpaper changed outside Vista. Quit other wallpaper apps and try again."
              return
            }
          }
        }
      }
    } catch { message = error.localizedDescription }
  }
  func next() async {
    guard applying.isEmpty else { return }
    let ready = items.filter { $0.ready }
    let picks = ready.filter { saved.contains($0.id) }
    let pool = picks.isEmpty ? ready : picks
    if let w = pool.filter({ $0.id != current }).randomElement() ?? pool.first { await apply(w) }
  }
  func schedule() {
    timer?.invalidate()
    prefs.set(interval, forKey: "minutes")
    if interval > 0 {
      timer = Timer.scheduledTimer(withTimeInterval: Double(interval * 60), repeats: true) {
        [weak self] _ in
        Task { @MainActor in await self?.next() }
      }
    }
  }
}
let cache = NSCache<NSString, NSImage>()
func thumbnail(_ w: Wall, _ size: Int) async -> NSImage? {
  let key = "\(size):\(w.url.path)" as NSString
  if let image = cache.object(forKey: key) { return image }
  var cg: CGImage?
  if w.movie {
    let g = AVAssetImageGenerator(asset: AVURLAsset(url: w.url))
    g.appliesPreferredTrackTransform = true
    g.maximumSize = CGSize(width: size, height: size)
    cg = try? await g.image(at: .zero).image
  } else if let src = CGImageSourceCreateWithURL(w.url as CFURL, nil) {
    cg = CGImageSourceCreateThumbnailAtIndex(
      src, 0,
      [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: size,
      ] as CFDictionary)
  }
  guard let cg else { return nil }
  let result = NSImage(cgImage: cg, size: .zero)
  cache.setObject(result, forKey: key, cost: cg.bytesPerRow * cg.height)
  return result
}
