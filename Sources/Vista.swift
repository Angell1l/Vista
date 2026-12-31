import SwiftUI

@MainActor final class VistaDelegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
  func applicationDidFinishLaunching(_ notification: Notification) {
    if let url = Bundle.main.url(forResource: "VistaMark", withExtension: "icns"),
      let icon = NSImage(contentsOf: url)
    {
      NSApp.applicationIconImage = icon
    }
  }
}

#if !TESTING
  @main
#endif
struct Vista: App {
  @NSApplicationDelegateAdaptor(VistaDelegate.self) var delegate
  @StateObject var library = Library()
  @StateObject var tray = TrayController()
  init() { cache.totalCostLimit = 195_000_000 }
  var body: some Scene {
    WindowGroup("Vista", id: "main") {
      Gallery().environmentObject(library).preferredColorScheme(.dark)
        .background(TraySetup(controller: tray, library: library))
        .frame(minWidth: 880, minHeight: 590).ignoresSafeArea()
    }.windowStyle(.hiddenTitleBar).defaultSize(width: 1280, height: 820)
      .commands {
        CommandGroup(replacing: .newItem) {
          Button("Show Vista") { tray.showGallery() }.keyboardShortcut("o", modifiers: .command)
        }
        CommandGroup(replacing: .appTermination) {
          Button("Close Vista Window") { tray.closeGallery() }.keyboardShortcut(
            "q", modifiers: .command)
          Button("Quit Vista") { NSApp.terminate(nil) }.keyboardShortcut(
            "q", modifiers: [.command, .option])
        }
        CommandGroup(after: .windowArrangement) {
          Button("Toggle Wallpaper Panel") { tray.toggle() }.keyboardShortcut(
            "p", modifiers: [.command, .option])
        }
      }
  }
}
struct Artwork: View {
  let wall: Wall
  var size = 640
  var play = false
  @State var image: NSImage?
  var body: some View {
    Color.white.opacity(0.05).overlay {
      if let image { Image(nsImage: image).resizable().scaledToFill() }
    }.clipped().overlay {
      if play && wall.movie { Film(url: wall.url).id(wall.id) }
    }.task(id: wall.url) {
      let picture = await Task.detached(priority: .userInitiated) { [wall, size] in
        await thumbnail(wall, size)
      }.value
      if !Task.isCancelled { image = picture }
    }
  }
}
struct Studio: View {
  @State var word = "Focus"
  @State var palette = 0
  @State var trail = true
  @State var error = ""
  @Environment(\.dismiss) var dismiss
  var done: (URL) -> Void
  var design: PrintDesign { PrintDesign(word: word, ink: Ink.options[palette], trail: trail) }
  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      Text("Type Studio").font(.title.bold())
      design.scaleEffect(0.5625).frame(width: 576, height: 360).clipShape(.rect(cornerRadius: 16))
      HStack {
        TextField("Your text", text: $word).textFieldStyle(.roundedBorder).controlSize(.large)
          .onChange(of: word) { word = String(word.prefix(48)) }
        Toggle("Motion blur", isOn: $trail).toggleStyle(.switch)
      }
      HStack(spacing: 11) {
        ForEach(Ink.options.indices, id: \.self) { i in
          Button {
            palette = i
          } label: {
            Circle().fill(Ink.options[i].paper).frame(width: 26, height: 26).padding(3)
              .overlay(Circle().stroke(.white.opacity(i == palette ? 1 : 0.2), lineWidth: 2))
          }.buttonStyle(.plain).help(Ink.options[i].name)
        }
        Spacer()
        Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("Save 6K") {
          do {
            let folder = support.appendingPathComponent("Vista/Posters")
            try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            let title = word.components(
              separatedBy: CharacterSet(charactersIn: "/:").union(.controlCharacters)
            ).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            let name = title + " — " + Ink.options[palette].name
            var url = folder.appendingPathComponent(name + ".png")
            var n = 1
            while fm.fileExists(atPath: url.path) {
              n += 1
              url = folder.appendingPathComponent(name + " \(n).png")
            }
            try design.write(to: url)
            done(url)
            dismiss()
          } catch { self.error = error.localizedDescription }
        }.keyboardShortcut(.defaultAction).disabled(
          word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
      if !error.isEmpty { Text(error) }
    }.padding(26)
  }
}
struct Gallery: View {
  @EnvironmentObject var lib: Library
  @State var tab = "Explore"
  @State var query = ""
  @State var filter = "All"
  @State var chosen = ""
  @State var settings = false
  @State var studio = false
  @State var clean = false
  @State var zoom = 1.0
  @State var offset = CGSize.zero
  @GestureState var drag = CGSize.zero
  @GestureState var pinch = 1.0
  @State var topID = 0
  @State var ranked = true
  @AppStorage("tileSize") var tileSize = 315.0
  @State var visible: Wall?
  @State var picture: NSImage?
  @Namespace var navSpace
  @Environment(\.accessibilityReduceMotion) var reduce
  var wall: Wall? {
    lib.items.first { $0.id == chosen } ?? lib.items.first { $0.id == lib.current }
      ?? lib.items.first
  }
  var results: [Wall] {
    lib.items.filter { w in
      (tab != "Favorites" || lib.saved.contains(w.id))
        && (query.isEmpty
          || (w.name + " " + w.source + " " + w.kind).localizedCaseInsensitiveContains(query))
        && (filter == "All" || filter == w.source || (filter == "Live" && w.movie))
    }
  }
  func select(_ w: Wall) {
    withAnimation(.smooth(duration: 0.36)) {
      chosen = w.id
      tab = "Explore"
      topID += 1
      zoom = 1
      offset = .zero
    }
  }
  func move(_ n: Int) {
    let list = ranked && lib.chart.contains(where: { $0.id == wall?.id }) ? lib.chart : lib.items
    if let w = wall, let i = list.firstIndex(of: w) {
      select(list[(i + n + list.count) % list.count])
    }
  }
  func icon(_ name: String, _ help: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: name).font(.system(size: 16, weight: .medium)).frame(width: 42, height: 42)
        .contentShape(Circle())
    }.buttonStyle(.plain).glassEffect(.regular.interactive(), in: .circle).help(help)
  }
  var navigation: some View {
    ZStack {
      HStack(spacing: 3) {
        ForEach(["Explore", "Library", "Favorites"], id: \.self) { t in
          Button {
            withAnimation(.snappy) {
              query = ""
              filter = "All"
              tab = t
              topID += 1
            }
          } label: {
            HStack(spacing: 7) {
              Image(
                systemName: t == "Explore" ? "safari" : t == "Library" ? "square.grid.2x2" : "heart"
              )
              Text(t)
            }.font(.system(size: 14, weight: .semibold)).padding(.horizontal, 17).frame(height: 36)
              .background {
                if tab == t {
                  Capsule().fill(.white.opacity(0.24)).matchedGeometryEffect(
                    id: "tab", in: navSpace)
                }
              }.contentShape(Capsule())
          }.buttonStyle(.plain)
        }
      }.padding(5).glassEffect(.regular, in: .capsule)
      HStack(spacing: 10) {
        Spacer()
        icon("slider.horizontal.3", "Settings") { settings.toggle() }.popover(
          isPresented: $settings
        ) { options }
      }.padding(.trailing, 26)
    }.frame(height: 90)
  }
  var options: some View {
    VStack(alignment: .leading, spacing: 15) {
      Text("Vista").font(.title2.bold())
      HStack {
        Button {
          settings = false
          if lib.add() {
            query = ""
            filter = "Imported"
            tab = "Library"
          }
        } label: {
          Label("Import", systemImage: "square.and.arrow.down")
        }
        Button {
          settings = false
          studio = true
        } label: {
          Label("Type Studio", systemImage: "textformat")
        }
      }.controlSize(.large)
      Divider()
      Picker("Shuffle every", selection: $lib.interval) {
        Text("Off").tag(0)
        Text("15 minutes").tag(15)
        Text("Hour").tag(60)
        Text("Day").tag(1440)
      }.onChange(of: lib.interval) { lib.schedule() }
      Text(
        "Shuffle uses favorites, or the whole library when none are saved. Keep Vista running for shuffle and live wallpapers. Changes apply to all displays."
      ).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      Button("Shuffle now") {
        Task {
          await lib.next()
          chosen = lib.current
        }
        settings = false
      }
      if lib.live { Button("Stop live wallpaper") { lib.stop() } }
      Divider()
      Button("Show local files") {
        try? fm.createDirectory(at: libraryURL, withIntermediateDirectories: true)
        NSWorkspace.shared.open(libraryURL)
      }
      Button("Refresh library") {
        lib.reload()
        settings = false
      }
    }.buttonStyle(.bordered).frame(width: 280).padding(22)
  }
  func footer(_ w: Wall, width: CGFloat) -> some View {
    VStack(spacing: 25) {
      HStack(alignment: .center, spacing: 12) {
        VStack(alignment: .leading, spacing: 6) {
          Text(w.name).id(w.id).transition(.blurReplace).font(.system(size: 38, weight: .bold))
            .tracking(-1.3).lineLimit(1).minimumScaleFactor(0.55)
          HStack(spacing: 10) {
            if lib.current == w.id {
              Label("Current", systemImage: "checkmark.circle.fill")
              Circle().frame(width: 3, height: 3)
            }
            Text(w.detail)
          }.font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.78))
        }
        Spacer()
        icon("chevron.left", "Previous") { move(-1) }.keyboardShortcut(.leftArrow, modifiers: [])
        icon("chevron.right", "Next") { move(1) }.keyboardShortcut(.rightArrow, modifiers: [])
        icon("arrow.up.left.and.arrow.down.right", "Preview") { clean = true }.keyboardShortcut(
          .space, modifiers: [])
        Heart(wall: w, size: 42)
        ApplyButton(wall: w)
      }.padding(.horizontal, 37)
      ChartRail(selected: w, width: width, select: select, ranked: $ranked)
      Button {
        topID -= 1
      } label: {
        Image(systemName: "chevron.compact.down").font(.title2.weight(.semibold)).frame(
          width: 76, height: 18)
      }.buttonStyle(.plain).help("Browse collections").padding(.top, -10)
    }.padding(.bottom, 12)
  }
  var categories: [String] { Array(Set(lib.items.map(\.source))).sorted() }
  var grid: some View {
    ScrollViewReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: 25) {
          HStack(spacing: 14) {
            Text(tab).font(.system(size: 38, weight: .bold)).tracking(-1.5)
            Text("\(results.count)").font(.title3.weight(.medium)).foregroundStyle(.secondary)
              .monospacedDigit()
            Spacer()
            HStack(spacing: 10) {
              Image(systemName: "square.grid.3x3")
              Slider(value: $tileSize, in: 225...495, step: 15).frame(width: 88).tint(.white)
                .accessibilityLabel("Thumbnail size")
              Image(systemName: "square.grid.2x2")
            }.padding(.horizontal, 15).frame(height: 40).glassEffect()
            HStack {
              Image(systemName: "magnifyingglass")
              TextField("Search", text: $query).textFieldStyle(.plain)
              if !query.isEmpty {
                Button {
                  query = ""
                } label: {
                  Image(systemName: "xmark.circle.fill")
                }.buttonStyle(.plain)
              }
            }.padding(.horizontal, 14).frame(width: 210, height: 40).glassEffect()
          }
          if tab != "Favorites" || lib.saved.count > 4 || filter != "All" {
            ScrollView(.horizontal) {
              HStack(spacing: 8) {
                ForEach(["All", "Live"] + categories.filter { $0 != "Motion" }, id: \.self) { cat in
                  Button {
                    withAnimation(.snappy) { filter = cat }
                  } label: {
                    Text(cat).font(.system(size: 13, weight: .semibold)).padding(.horizontal, 15)
                      .frame(height: 34)
                      .foregroundStyle(filter == cat ? Color.black : .white)
                      .background(filter == cat ? .white : Color.white.opacity(0.09), in: Capsule())
                      .contentShape(Capsule())
                  }.buttonStyle(.plain)
                }
              }
            }.scrollIndicators(.never)
          }
          if results.isEmpty {
            VStack(spacing: 20) {
              Image(systemName: "heart").font(.system(size: 44, weight: .light))
              Text(
                tab == "Favorites" && lib.saved.isEmpty
                  ? "Your favorites will appear here" : "No matching wallpapers"
              ).font(.title2.bold())
              Button("Browse library") {
                tab = "Library"
                query = ""
                filter = "All"
              }.buttonStyle(.glass).controlSize(.large)
            }.frame(maxWidth: .infinity).padding(.vertical, 100)
          } else if tab == "Favorites" && results.count <= 2 {
            HStack(spacing: 20) {
              ForEach(results) { w in
                Card(wall: w) { select(w) }.frame(maxWidth: tileSize * 2.45)
              }
            }.frame(maxWidth: .infinity, alignment: .leading)
          } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: tileSize), spacing: 18)], spacing: 18) {
              ForEach(results) { w in
                Card(wall: w) { select(w) }.modifier(ShelfMotion()).transition(
                  .scale(scale: 0.88).combined(with: .opacity))
              }
            }.animation(.snappy(duration: 0.24), value: tileSize)
          }
        }.padding(.horizontal, 34).padding(.top, 100).padding(.bottom, 48).background(Momentum())
          .id("start")
      }.scrollIndicators(.never)
        .onChange(of: topID) { withAnimation { proxy.scrollTo("start", anchor: .top) } }
    }
  }
  var collections: some View {
    LazyVStack(alignment: .leading, spacing: 32) {
      ForEach(categories, id: \.self) { cat in
        let group = lib.items.filter { $0.source == cat }
        if !group.isEmpty {
          VStack(alignment: .leading, spacing: 14) {
            Button {
              withAnimation {
                tab = "Library"
                query = ""
                filter = cat
              }
            } label: {
              HStack {
                Text(cat == "Motion" ? "Live" : cat).font(.system(size: 27, weight: .bold))
                  .tracking(-0.7)
                Image(systemName: "chevron.right").font(.headline).foregroundStyle(.secondary)
              }
            }.buttonStyle(.plain).padding(.horizontal, 34)
            ScrollView(.horizontal) {
              LazyHStack(spacing: 16) {
                ForEach(group) { w in
                  Card(wall: w) { select(w) }.frame(width: tileSize).modifier(
                    ShelfMotion(horizontal: true))
                }
              }.scrollTargetLayout().padding(.horizontal, 34).padding(.vertical, 6)
            }.scrollIndicators(.never)
          }.modifier(ShelfMotion())
        }
      }
    }.padding(.vertical, 32)
  }
  func explore(_ w: Wall, _ size: CGSize) -> some View {
    ScrollViewReader { proxy in
      ScrollView {
        VStack(spacing: 0) {
          ZStack(alignment: .bottom) {
            Color.clear.contentShape(Rectangle()).onTapGesture { clean = true }
            LinearGradient(
              stops: [
                .init(color: .clear, location: 0.36),
                .init(color: .black.opacity(0.59), location: 0.61),
                .init(color: .black.opacity(0.80), location: 0.76),
                .init(color: Color(white: 0.055), location: 1),
              ], startPoint: .top, endPoint: .bottom
            ).allowsHitTesting(false)
            footer(w, width: size.width)
              .visualEffect { [reduce] view, geo in
                let distance = min(
                  1, max(0, (size.height - geo.frame(in: .scrollView).maxY) / max(1, size.height)))
                return view.scaleEffect(reduce ? 1 : 1 - 0.14 * distance).opacity(
                  reduce ? 1 : 1 - 0.8 * distance)
              }
          }.frame(height: size.height).id("hero")
          collections.padding(.top, 58).background(Color(white: 0.055)).id("more")
        }.background(Momentum())
      }.scrollIndicators(.never)
        .onChange(of: topID) { old, new in
          withAnimation(.smooth(duration: 0.46)) {
            proxy.scrollTo(new > old ? "hero" : "more", anchor: .top)
          }
        }
    }
  }
  func zoomed(_ size: CGSize) -> CGSize {
    let z = max(1, min(4, zoom * pinch))
    let x = size.width * (z - 1) / 2
    let y = size.height * (z - 1) / 2
    return CGSize(
      width: max(-x, min(x, offset.width + drag.width)),
      height: max(-y, min(y, offset.height + drag.height)))
  }
  func preview(_ size: CGSize) -> some View {
    ZStack {
      Color.clear.contentShape(Rectangle())
        .gesture(
          MagnifyGesture().updating($pinch) { value, state, _ in state = value.magnification }
            .onEnded { value in zoom = min(4, max(1, zoom * value.magnification)) }
        )
        .simultaneousGesture(
          DragGesture().updating($drag) { value, state, _ in state = value.translation }.onEnded {
            value in
            let x = size.width * (zoom - 1) / 2
            let y = size.height * (zoom - 1) / 2
            offset = CGSize(
              width: max(-x, min(x, offset.width + value.translation.width)),
              height: max(-y, min(y, offset.height + value.translation.height)))
          }
        )
        .onTapGesture(count: 2) {
          withAnimation {
            zoom = zoom > 1 ? 1 : 2
            offset = .zero
          }
        }
      VStack {
        HStack {
          Spacer()
          icon("xmark", "Close preview") { clean = false }.keyboardShortcut(.cancelAction)
        }
        Spacer()
        HStack(spacing: 16) {
          Button {
            zoom = max(1, zoom - 0.25)
          } label: {
            Image(systemName: "minus.magnifyingglass")
          }.keyboardShortcut("-", modifiers: .command)
          Slider(value: $zoom, in: 1...4).frame(width: 145).tint(.white).accessibilityLabel("Zoom")
          Button {
            zoom = min(4, zoom + 0.25)
          } label: {
            Image(systemName: "plus.magnifyingglass")
          }.keyboardShortcut("=", modifiers: .command)
          Button("\(Int(zoom*100))%") {
            zoom = 1
            offset = .zero
          }.monospacedDigit().frame(width: 48)
        }.buttonStyle(.plain).font(.headline).padding(.horizontal, 20).frame(height: 46)
          .glassEffect()
      }.padding(26)
    }.onDisappear {
      zoom = 1
      offset = .zero
    }
  }
  func backdrop(_ w: Wall, _ size: CGSize) -> some View {
    ZStack {
      if let picture, let visible {
        Color.clear.overlay { Image(nsImage: picture).resizable().scaledToFill() }.clipped()
          .overlay { if visible.movie && tab == "Explore" { Film(url: visible.url) } }
          .id(visible.id)
          .transition(
            reduce
              ? .opacity
              : .asymmetric(
                insertion: .opacity.combined(with: .scale(scale: 1.055)),
                removal: .opacity.combined(with: .scale(scale: 0.98))))
      }
    }.frame(width: size.width, height: size.height)
      .scaleEffect(clean ? max(1, min(4, zoom * pinch)) : 1).offset(clean ? zoomed(size) : .zero)
      .task(id: w.url) {
        let image = await Task.detached(priority: .userInitiated) { await thumbnail(w, 3840) }.value
        guard !Task.isCancelled else { return }
        withAnimation(.smooth(duration: 0.44)) {
          picture = image
          visible = w
        }
      }
  }
  var body: some View {
    GeometryReader { geo in
      ZStack {
        Color(white: 0.06)
        if let w = wall {
          backdrop(w, geo.size).allowsHitTesting(false)
          if clean {
            preview(geo.size)
          } else {
            if tab == "Explore" {
              explore(w, geo.size)
            } else {
              Rectangle().fill(.regularMaterial).overlay(.black.opacity(0.55))
              grid.transition(.opacity.combined(with: .offset(y: 12)))
            }
            VStack {
              navigation
              Spacer()
            }.background(alignment: .top) {
              LinearGradient(
                colors: [.black.opacity(0.52), .black.opacity(0.26), .clear], startPoint: .top,
                endPoint: .bottom
              ).frame(height: 110).allowsHitTesting(false)
            }
          }
        }
        if let success = lib.applied {
          VStack {
            HStack(spacing: 13) {
              Artwork(wall: success, size: 180).frame(width: 68, height: 44).clipShape(
                .rect(cornerRadius: 9))
              VStack(alignment: .leading, spacing: 3) {
                Text(success.movie ? "Live wallpaper playing" : "Wallpaper set").font(.headline)
                Text(success.name).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
              }
              Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.palette)
                .foregroundStyle(.black, .mint).font(.title).padding(.horizontal, 6)
                .symbolEffect(.bounce, value: lib.current)
            }.padding(10).glassEffect(.regular, in: .rect(cornerRadius: 19)).shadow(
              color: .black.opacity(0.22), radius: 20, y: 6)
            Spacer()
          }.padding(.top, 88).transition(
            .opacity.combined(with: .offset(y: -26)).combined(
              with: .scale(scale: 0.9, anchor: .top))
          ).allowsHitTesting(false)
        }
        if !lib.message.isEmpty {
          VStack {
            Text(lib.message).padding(15).glassEffect().padding(.top, 88)
            Spacer()
          }.task(id: lib.message) {
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { lib.message = "" }
          }
        }
      }.clipped().foregroundStyle(.white).animation(.smooth(duration: 0.28), value: clean)
    }.sheet(isPresented: $studio) {
      Studio { url in
        lib.reload()
        if let w = lib.items.first(where: { $0.url == url }) { select(w) }
      }
    }.onReceive(
      NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
    ) { _ in lib.refreshCurrent() }
  }
}
