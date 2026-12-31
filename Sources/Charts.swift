import SwiftUI

enum Chart {
  static let picks = [
    "Landscapes/Solstice", "Larp/Quiet Money", "Motion/Borealis", "Type/Vision",
    "Landscapes/Polar Night", "Larp/Buy Back Your Time", "Type/Locked In", "Motion/Solar Wind",
    "Landscapes/Evergreen", "Larp/Equity",
  ]
  static func rank(_ items: [Wall], counts: [String: Int]) -> [Wall] {
    let active = items.filter { counts[$0.id, default: 0] > 0 }.sorted {
      let a = counts[$0.id, default: 0]
      let b = counts[$1.id, default: 0]
      if a != b { return a > b }
      let i = picks.firstIndex(of: $0.id) ?? 100
      let j = picks.firstIndex(of: $1.id) ?? 100
      return i == j ? $0.id < $1.id : i < j
    }
    var ranked = Array(active.prefix(10))
    for item in picks.compactMap({ id in items.first { $0.id == id } }) + items {
      if ranked.count == 10 { break }
      if !ranked.contains(where: { $0.id == item.id }) { ranked.append(item) }
    }
    return ranked
  }
}

struct ChartRail: View {
  @EnvironmentObject var lib: Library
  @Environment(\.accessibilityReduceMotion) var reduce
  let selected: Wall
  var width: CGFloat
  var select: (Wall) -> Void
  @Binding var ranked: Bool
  @State var left: String?
  private var entries: [Wall] { ranked ? lib.chart : lib.items }
  private var count: Int { max(2, Int(width / 450)) }
  private var cardWidth: CGFloat { min(332, max(222, width * 0.168)) }
  private var imageHeight: CGFloat { cardWidth * 9 / 16 }
  var body: some View {
    VStack(spacing: 4) {
      HStack(spacing: 13) {
        Text(ranked ? "Top 10" : "All wallpapers").font(.system(size: 36, weight: .black)).tracking(
          -1.6)
        if ranked {
          Text(lib.counts.isEmpty ? "WALLPAPERS\nON VISTA" : "YOUR PICKS\nON VISTA")
            .font(.system(size: 10, weight: .heavy)).tracking(2).lineSpacing(2).foregroundStyle(
              .white.opacity(0.66)
            )
            .help(
              "Your most used wallpapers on this Mac, with remaining spots filled by Vista picks.")
        }
        Spacer()
        Button(ranked ? "View all" : "Top 10") { withAnimation(.smooth) { ranked.toggle() } }
          .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.84))
        ForEach([-1, 1], id: \.self) { step in
          Button {
            let start = entries.firstIndex { $0.id == left } ?? 0
            let target = max(0, min(entries.count - count, start + count * step))
            if entries.indices.contains(target) {
              withAnimation(.smooth(duration: 0.5)) { left = entries[target].id }
            }
          } label: {
            Image(systemName: step < 0 ? "chevron.left" : "chevron.right").font(
              .system(size: 12, weight: .semibold)
            ).frame(width: 30, height: 30).glassEffect(.regular.interactive(), in: .circle)
          }
          .help(step < 0 ? "Previous group" : "Next group")
        }
      }.buttonStyle(.plain).padding(.horizontal, 37)
      ScrollView(.horizontal) {
        LazyHStack(spacing: ranked ? cardWidth * 0.15 : 18) {
          ForEach(Array(entries.enumerated()), id: \.element.id) { i, item in
            if ranked {
              CinemaTile(wall: item, number: i + 1, width: cardWidth) { select(item) }.id(item.id)
            } else {
              Thumb(wall: item, picked: item.id == selected.id) { select(item) }.frame(
                width: cardWidth
              ).id(item.id)
            }
          }
        }.scrollTargetLayout().padding(.vertical, 10)
      }.contentMargins(.horizontal, 38, for: .scrollContent)
        .scrollPosition(id: $left, anchor: .leading)
        .scrollIndicators(.never).frame(height: ranked ? imageHeight + 70 : cardWidth / 1.6 + 20)
        .onChange(of: ranked) { left = entries.first?.id }
        .onChange(of: selected.id) { _, id in
          if let i = entries.firstIndex(where: { $0.id == id }) {
            let start = entries.firstIndex { $0.id == left } ?? 0
            if i < start || i >= start + count {
              withAnimation(.smooth) { left = entries[max(0, i - count / 2)].id }
            }
          }
        }
    }
  }
}

private struct RankOutline: Shape {
  let number: Int
  func path(in rect: CGRect) -> Path {
    let font = NSFont.systemFont(ofSize: 220, weight: .black) as CTFont
    let combined = CGMutablePath()
    var x = CGFloat.zero
    for var ch in String(number).utf16 {
      var glyph = CGGlyph()
      guard CTFontGetGlyphsForCharacters(font, &ch, &glyph, 1),
        let path = CTFontCreatePathForGlyph(font, glyph, nil)
      else { continue }
      combined.addPath(path, transform: CGAffineTransform(translationX: x, y: 0))
      x += path.boundingBoxOfPath.width + 7
    }
    let box = combined.boundingBoxOfPath
    guard box.height > 0 else { return Path() }
    let s = rect.height / box.height
    let tx = rect.minX - box.minX * s
    return Path(combined.normalized(using: .winding)).applying(
      CGAffineTransform(a: s, b: 0, c: 0, d: -s, tx: tx, ty: rect.maxY + box.minY * s))
  }
}
private struct CinemaTile: View {
  let wall: Wall
  let number: Int
  let width: CGFloat
  let tap: () -> Void
  @State private var hover = false
  @Environment(\.accessibilityReduceMotion) var reduce
  var body: some View {
    let h = width * 9 / 16
    let inset = width * (number == 10 ? 0.53 : 0.27)
    Button(action: tap) {
      ZStack(alignment: .topLeading) {
        RankOutline(number: number)
          .stroke(
            .white.opacity(hover ? 0.83 : 0.39),
            style: StrokeStyle(lineWidth: width / 137, lineJoin: .round)
          )
          .frame(width: inset, height: h * 1.035).offset(y: -h * 0.035)
        VStack(alignment: .leading, spacing: 8) {
          Artwork(wall: wall, size: 800, play: hover).frame(width: width, height: h)
            .clipShape(.rect(cornerRadius: width * 0.06))
            .overlay(
              RoundedRectangle(cornerRadius: width * 0.06).strokeBorder(
                .white.opacity(hover ? 0.6 : 0.12))
            )
            .scaleEffect(hover && !reduce ? 1.035 : 1)
            .shadow(color: .black.opacity(0.28), radius: 7, y: 4)
          VStack(alignment: .leading, spacing: 3) {
            Text(wall.name).font(.system(size: 15, weight: .bold)).lineLimit(1)
            HStack(spacing: 5) {
              Text(wall.movie ? "Live" : "Still")
              Text("·")
              Image(systemName: wall.movie ? "livephoto" : "square.stack.3d.up").font(
                .system(size: 10))
              Text(wall.source)
            }.font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.58))
          }
        }.padding(.leading, inset)
      }.contentShape(Rectangle())
    }.buttonStyle(.plain).onHover { hover = $0 }.animation(.smooth(duration: 0.23), value: hover)
      .accessibilityLabel("Rank \(number), \(wall.name)")
  }
}

struct ShelfMotion: ViewModifier {
  @Environment(\.accessibilityReduceMotion) var reduce
  var horizontal = false
  func body(content: Content) -> some View {
    content.scrollTransition(
      .interactive.threshold(.visible(0.65)), axis: horizontal ? .horizontal : .vertical
    ) { [reduce] view, phase in
      let t = reduce ? 0 : phase.value
      return view.scaleEffect(1 - 0.035 * abs(t)).opacity(1 - abs(t) * 0.22)
    }
  }
}
