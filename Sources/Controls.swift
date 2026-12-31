import SwiftUI

struct Heart: View {
  @EnvironmentObject var lib: Library
  let wall: Wall
  var size: CGFloat = 38
  @State var burst = false
  @State var radius = 0.0
  @Environment(\.accessibilityReduceMotion) var reduce
  var liked: Bool { lib.saved.contains(wall.id) }
  var body: some View {
    Button {
      let adding = !liked
      withAnimation(.spring(duration: 0.35, bounce: 0.22)) { lib.favorite(wall) }
      if adding && !reduce {
        radius = 0
        burst = true
        withAnimation(.easeOut(duration: 0.46)) { radius = 1 }
        Task {
          try? await Task.sleep(for: .milliseconds(520))
          burst = false
        }
      }
    } label: {
      Image(systemName: liked ? "heart.fill" : "heart")
        .contentTransition(.symbolEffect(.replace))
        .symbolEffect(.bounce, value: liked)
        .font(.system(size: size * 0.43, weight: .semibold))
        .foregroundStyle(liked ? Color(red: 1, green: 0.31, blue: 0.46) : .white)
        .frame(width: size, height: size).contentShape(Circle())
    }.buttonStyle(.plain).glassEffect(
      .regular.tint(.black.opacity(0.15)).interactive(), in: .circle
    )
    .overlay {
      if burst {
        ZStack {
          ForEach(0..<9, id: \.self) { i in
            Circle().fill(i % 2 == 0 ? Color.pink : Color.white).frame(width: 5, height: 5)
              .offset(y: -size * 0.82).rotationEffect(.degrees(Double(i) * 40))
          }
        }.frame(width: size, height: size)
          .scaleEffect(0.28 + 0.85 * radius).opacity(1 - radius)
          .allowsHitTesting(false)
      }
    }.help(liked ? "Remove from Favorites" : "Add to Favorites")
  }
}

struct Card: View {
  let wall: Wall
  var action: () -> Void
  @EnvironmentObject var lib: Library
  @State var hover = false
  var body: some View {
    ZStack(alignment: .topTrailing) {
      Button(action: action) {
        Artwork(wall: wall, size: 880, play: hover).aspectRatio(1.60, contentMode: .fit)
          .scaleEffect(hover ? 1.065 : 1)
          .overlay(
            LinearGradient(
              colors: [.clear, .black.opacity(0.05), .black.opacity(0.73)], startPoint: .center,
              endPoint: .bottom)
          )
          .overlay(alignment: .bottomLeading) {
            HStack(spacing: 7) {
              if lib.current == wall.id { Image(systemName: "checkmark.circle.fill") }
              if wall.movie { Image(systemName: "livephoto") }
              Text(wall.name).lineLimit(1).font(.system(size: 16, weight: .semibold))
              Spacer()
              if hover {
                Image(systemName: "arrow.up.right").font(.caption.bold()).frame(
                  width: 27, height: 27
                ).glassEffect(.regular, in: .circle).transition(.scale.combined(with: .opacity))
              }
            }.foregroundStyle(.white).padding(.horizontal, 16).frame(height: 54)
          }.clipShape(.rect(cornerRadius: 21))
          .modifier(HoverLight(active: $hover, corner: 21))
          .contentShape(.rect(cornerRadius: 21))
      }.buttonStyle(.plain).accessibilityLabel(wall.name)
      if hover || lib.saved.contains(wall.id) {
        Heart(wall: wall, size: 34).padding(12).transition(
          .opacity.combined(with: .scale(scale: 0.8)))
      }
    }.offset(y: hover ? -3 : 0).shadow(color: .black.opacity(hover ? 0.34 : 0), radius: 10, y: 6)
      .onHover { hover = $0 }.animation(.smooth(duration: 0.26), value: hover)
  }
}

struct HoverLight: ViewModifier {
  @Binding var active: Bool
  var corner: CGFloat
  @State private var center = UnitPoint.center
  @State private var size = CGSize.zero
  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: corner)
    return content.overlay {
      ZStack {
        shape.fill(
          RadialGradient(
            colors: [.white.opacity(0.13), .clear], center: center, startRadius: 0,
            endRadius: size.width * 0.65)
        ).opacity(active ? 1 : 0)
        shape.strokeBorder(
          RadialGradient(
            colors: [.white.opacity(0.85), .white.opacity(0.12)], center: center, startRadius: 0,
            endRadius: size.width * 0.62), lineWidth: 1.2
        ).opacity(active ? 1 : 0.12)
      }.allowsHitTesting(false)
    }
    .onGeometryChange(for: CGSize.self) {
      $0.size
    } action: {
      size = $0
    }
    .contentShape(shape)
    .onHover { active = $0 }
    .onContinuousHover { phase in
      if case .active(let p) = phase {
        if !active { active = true }
        center = UnitPoint(x: p.x / max(1, size.width), y: p.y / max(1, size.height))
      }
    }
  }
}

struct Thumb: View {
  var wall: Wall
  var picked = false
  var compact = false
  var action: () -> Void
  @State private var hovering = false
  @State private var flash = false
  @State private var pulse = 0
  var over: Bool { hovering || flash }
  @Environment(\.accessibilityReduceMotion) var reduce
  var corner: CGFloat { compact ? 11 : 17 }
  var body: some View {
    Button {
      flash = true
      pulse += 1
      action()
    } label: {
      Artwork(wall: wall, size: compact ? 340 : 640, play: over).aspectRatio(1.6, contentMode: .fit)
        .scaleEffect(over && !reduce ? 1.085 : 1)
        .overlay {
          if over {
            LinearGradient(
              colors: [.clear, .black.opacity(0.76)], startPoint: .center, endPoint: .bottom
            )
            .overlay(alignment: .bottomLeading) {
              Text(wall.name).font(.system(size: compact ? 11 : 14, weight: .semibold)).lineLimit(1)
                .foregroundStyle(.white).padding(compact ? 8 : 13)
                .transition(.offset(y: 7).combined(with: .opacity))
            }.transition(.opacity)
          }
        }.clipShape(.rect(cornerRadius: corner))

        .overlay(alignment: .topTrailing) {
          if picked {
            Image(systemName: "checkmark").font(.system(size: compact ? 10 : 12, weight: .heavy))
              .foregroundStyle(.black)
              .frame(width: compact ? 19 : 26, height: compact ? 19 : 26)
              .background(.white, in: Circle()).shadow(color: .black.opacity(0.32), radius: 4, y: 2)
              .padding(compact ? 6 : 11).transition(.scale.combined(with: .opacity))
          }
        }.contentShape(.rect(cornerRadius: corner))
        .shadow(color: .black.opacity(over ? 0.38 : 0.1), radius: over ? 7 : 2, y: 4)
    }.buttonStyle(.plain)
      .modifier(HoverLight(active: $hovering, corner: corner))
      .offset(y: over && !reduce ? (compact ? -2 : -5) : 0)
      .animation(.spring(duration: 0.32, bounce: 0.13), value: over)
      .task(id: pulse) {
        guard pulse > 0 else { return }
        try? await Task.sleep(for: .milliseconds(1350))
        if !Task.isCancelled { flash = false }
      }
      .onChange(of: picked) { if !picked { flash = false } }
      .accessibilityLabel(wall.name).accessibilityAddTraits(picked ? .isSelected : [])
  }
}

struct ApplyButton: View {
  @EnvironmentObject var lib: Library
  let wall: Wall
  var compact = false
  var busy: Bool { lib.applying == wall.id }
  var done: Bool { lib.applied?.id == wall.id }
  var body: some View {
    Button {
      lib.request(wall)
    } label: {
      HStack(spacing: 8) {
        if busy {
          ProgressView().controlSize(.small).environment(\.colorScheme, .light)
        } else {
          Image(systemName: done ? "checkmark.circle.fill" : "desktopcomputer").contentTransition(
            .symbolEffect(.replace))
        }
        Text(done ? "Wallpaper Set" : busy ? "Applying…" : "Set Wallpaper").contentTransition(
          .opacity)
      }.font(.system(size: compact ? 13 : 14, weight: .semibold)).frame(
        width: compact ? 126 : 144, height: compact ? 26 : 33
      )
      .foregroundStyle(.black).padding(.horizontal, 14).frame(height: compact ? 38 : 44)
      .background(done ? Color.mint : Color.white, in: Capsule()).contentShape(Capsule())
    }.buttonStyle(.plain).shadow(color: .black.opacity(0.2), radius: 5, y: 2)
      .animation(.snappy, value: busy).animation(.spring(duration: 0.38, bounce: 0.28), value: done)
      .allowsHitTesting(!done && lib.applying.isEmpty)
  }
}
struct Tray: View {
  let showMain: () -> Void
  @EnvironmentObject var lib: Library
  @State var selected = ""
  @State var category = "All"
  var pool: [Wall] {
    lib.items.filter {
      category == "All"
        || (category == "Favorites" ? lib.saved.contains($0.id) : $0.source == category)
    }
  }
  var pick: Wall? {
    lib.items.first { $0.id == selected } ?? lib.items.first { $0.id == lib.current }
      ?? lib.items.first
  }
  var categories: [String] {
    ["All", "Favorites", "Larp"] + Set(lib.items.map(\.source)).subtracting(["Larp"]).sorted()
  }
  func choose(_ item: Wall?) {
    if let item { withAnimation(.smooth(duration: 0.28)) { selected = item.id } }
  }
  func cycle(_ n: Int) {
    let list = pool
    guard !list.isEmpty else { return }
    let i = list.firstIndex { $0.id == pick?.id } ?? (n > 0 ? -1 : 0)
    choose(list[(i + n + list.count) % list.count])
  }
  func tool(_ name: String, _ help: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: name).font(.system(size: 14, weight: .semibold)).frame(
        width: 33, height: 33
      ).contentShape(Circle())
    }
    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: .circle).help(help)
  }
  func hero(_ w: Wall) -> some View {
    ZStack {
      Artwork(wall: w, size: 1000, play: w.movie).id(w.id).transition(
        .opacity.combined(with: .scale(scale: 1.04)))
      LinearGradient(
        colors: [.black.opacity(0.26), .clear, .black.opacity(0.80)], startPoint: .top,
        endPoint: .bottom)
      VStack(alignment: .leading) {
        HStack {
          Button(action: showMain) {
            Label("Open Vista", systemImage: "arrow.up.right.square").font(
              .system(size: 12, weight: .semibold)
            ).padding(.horizontal, 13).frame(height: 33)
          }.buttonStyle(.plain).glassEffect(.regular.interactive())
          Spacer()
          Heart(wall: w, size: 33)
        }
        Spacer()
        if lib.current == w.id {
          Label("On Desktop", systemImage: "checkmark.circle.fill").font(.caption.weight(.semibold))
        }
        HStack {
          Text(w.name).font(.system(size: 25, weight: .bold)).tracking(-0.7).lineLimit(1)
            .minimumScaleFactor(0.64).id(w.id).transition(.blurReplace)
          Spacer()
          tool("chevron.left", "Previous") { cycle(-1) }
          tool("chevron.right", "Next") { cycle(1) }
        }
      }.padding(15)
    }.frame(height: 214).clipShape(.rect(cornerRadius: 21))
  }
  var gallery: some View {
    VStack(spacing: 8) {
      HStack(spacing: 8) {
        Menu {
          ForEach(categories, id: \.self) { c in
            Button {
              category = c
              choose(pool.first)
            } label: {
              if category == c { Label(c, systemImage: "checkmark") } else { Text(c) }
            }
          }
        } label: {
          HStack(spacing: 6) {
            Text(category == "All" ? "All wallpapers" : category)
            Image(systemName: "chevron.down").font(.caption.bold())
          }
          .font(.system(size: 16, weight: .semibold))
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        Text("\(pool.count)").foregroundStyle(.secondary).monospacedDigit()
        Spacer()
        Button {
          category = category == "Larp" ? "All" : "Larp"
          choose(pool.first)
        } label: {
          Text("Larp").font(.system(size: 12, weight: .semibold)).padding(.horizontal, 13).frame(
            height: 28
          )
          .foregroundStyle(category == "Larp" ? Color.black : .white).background(
            category == "Larp" ? .white : .white.opacity(0.13), in: Capsule())
        }.buttonStyle(.plain)
        Button {
          category = category == "Favorites" ? "All" : "Favorites"
          choose(pool.first)
        } label: {
          Image(systemName: category == "Favorites" ? "heart.fill" : "heart").frame(
            width: 30, height: 28)
        }.buttonStyle(.plain).help("Favorites")
      }.padding(.horizontal, 6)
      ScrollViewReader { proxy in
        ScrollView {
          LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 3), spacing: 8
          ) {
            ForEach(pool) { w in
              Thumb(wall: w, picked: pick?.id == w.id, compact: true) { choose(w) }.id(w.id)
            }
          }.padding(.vertical, 4)
          if pool.isEmpty {
            Text("Save a wallpaper with the heart.").foregroundStyle(.secondary).padding(.top, 64)
          }
        }.frame(height: 178).scrollIndicators(.never)
          .onChange(of: selected, initial: true) { _, id in
            withAnimation(.smooth) { proxy.scrollTo(id) }
          }
      }
    }
  }
  var body: some View {
    VStack(spacing: 12) {
      if let w = pick {
        hero(w)
        gallery
        HStack(spacing: 9) {
          tool("shuffle", "Random preview") {
            choose(pool.filter { $0.id != w.id }.randomElement())
          }
          Menu {
            if lib.live { Button("Stop live wallpaper") { lib.stop() } }
            Button("Refresh library") { lib.reload() }
            Divider()
            Button("Quit Vista") { NSApp.terminate(nil) }
          } label: {
            Image(systemName: "ellipsis").frame(width: 33, height: 33)
          }
          .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 33, height: 33)
          .glassEffect(.regular.interactive(), in: .circle)
          Spacer()
          ApplyButton(wall: w, compact: true)
        }.padding(.horizontal, 4)
        if !lib.message.isEmpty {
          Text(lib.message).font(.caption).foregroundStyle(.secondary).task(id: lib.message) {
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { lib.message = "" }
          }
        }
      }
    }.padding(12).frame(width: 422)
      .foregroundStyle(.white)
      .background {
        ZStack {
          DesktopMaterial()
          if let w = pick {
            Artwork(wall: w, size: 120).scaleEffect(1.25).blur(radius: 46).saturation(1.5).opacity(
              0.19)
          }
          LinearGradient(
            colors: [.white.opacity(0.12), .black.opacity(0.21), .black.opacity(0.08)],
            startPoint: .topLeading, endPoint: .bottomTrailing)
        }.clipShape(.rect(cornerRadius: 32)).allowsHitTesting(false)
      }
      .glassEffect(.clear.tint(.black.opacity(0.16)), in: .rect(cornerRadius: 32))
      .overlay {
        RoundedRectangle(cornerRadius: 32).strokeBorder(
          LinearGradient(
            colors: [.white.opacity(0.75), .white.opacity(0.09), .white.opacity(0.40)],
            startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.1
        )
        .allowsHitTesting(false)
      }
      .preferredColorScheme(.dark)
      .onAppear {
        lib.refreshCurrent()
        selected = lib.current
        category = "All"
      }
  }
}
