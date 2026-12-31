import SwiftUI

struct Ink: Identifiable {
  let name: String
  let paper: Color
  let color: Color
  var id: String { name }
  static let options = [
    Ink(name: "Graphite", paper: Color(white: 0.89), color: Color(white: 0.055)),
    Ink(
      name: "Signal", paper: Color(red: 0.99, green: 0.30, blue: 0.10),
      color: Color(red: 0.14, green: 0.05, blue: 0.04)),
    Ink(name: "Klein", paper: Color(red: 0.08, green: 0.18, blue: 0.84), color: .white),
    Ink(
      name: "Pine", paper: Color(red: 0.74, green: 0.82, blue: 0.76),
      color: Color(red: 0.04, green: 0.24, blue: 0.18)),
    Ink(name: "Carbon", paper: Color(white: 0.055), color: Color(white: 0.93)),
    Ink(
      name: "Rose", paper: Color(red: 1, green: 0.78, blue: 0.81),
      color: Color(red: 0.78, green: 0.03, blue: 0.06)),
  ]
}
struct PrintDesign: View {
  var word: String
  var ink: Ink
  var trail: Bool
  var type: some View {
    Text(verbatim: word.uppercased()).font(.system(size: 103, weight: .black)).tracking(-5)
      .lineLimit(1).minimumScaleFactor(0.12).frame(width: 670, height: 138)
  }
  var body: some View {
    ZStack {
      ink.paper
      if trail {
        ForEach(1...30, id: \.self) { i in
          let k = Double(i) / 30
          type.offset(x: 48 * k * k, y: 95 * k).opacity(0.095 * (1 - k))
        }.compositingGroup().blur(radius: 4)
      }
      type.blur(radius: trail ? 1.4 : 0)
      VStack {
        HStack {
          Text("●   TYPE STUDY")
          Spacer()
          Text("01 / 01")
        }
        Spacer()
        HStack {
          Text(ink.name.uppercased())
          Spacer()
          Text("✳")
        }
      }.font(.system(size: 8, weight: .semibold, design: .monospaced)).tracking(1.5).padding(30)
    }.foregroundStyle(ink.color).frame(width: 1024, height: 640)
  }
  @MainActor func write(to url: URL) throws {
    let render = ImageRenderer(content: self)
    render.scale = 6
    guard let cg = render.cgImage,
      let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])
    else { throw CocoaError(.fileWriteUnknown) }
    try data.write(to: url, options: .atomic)
  }
}
