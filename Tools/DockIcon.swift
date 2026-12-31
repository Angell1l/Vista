import SwiftUI

// The two strokes share the same slant and terminal angle at every size.
struct VistaMark: View {
  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 185, style: .continuous)
        .fill(.black).frame(width: 824, height: 824)
      Path { p in
        p.move(to: .init(x: 205, y: 360))
        p.addLine(to: .init(x: 345, y: 360))
        p.addLine(to: .init(x: 385, y: 605))
        p.addLine(to: .init(x: 515, y: 360))
        p.addLine(to: .init(x: 657, y: 360))
        p.addLine(to: .init(x: 439, y: 748))
        p.addLine(to: .init(x: 283, y: 748))
        p.closeSubpath()
        p.move(to: .init(x: 691, y: 360))
        p.addLine(to: .init(x: 815, y: 360))
        p.addLine(to: .init(x: 742, y: 748))
        p.addLine(to: .init(x: 618, y: 748))
        p.closeSubpath()
        p.addEllipse(in: CGRect(x: 709, y: 182, width: 141, height: 141))
      }.fill(.white).offset(x: -12, y: 16)
    }.frame(width: 1024, height: 1024)
  }
}
@main struct DockIcon {
  @MainActor static func main() throws {
    let renderer = ImageRenderer(content: VistaMark())
    guard let image = renderer.cgImage,
      let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else { throw CocoaError(.fileWriteUnknown) }
    try data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
  }
}
