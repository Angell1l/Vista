import AppKit
import SwiftUI

struct DesktopMaterial: NSViewRepresentable {
  func makeNSView(context: Context) -> NSVisualEffectView {
    let effect = NSVisualEffectView()
    effect.blendingMode = .behindWindow
    effect.material = .underWindowBackground
    effect.state = .active
    effect.appearance = NSAppearance(named: .darkAqua)
    effect.alphaValue = 0.62
    effect.wantsLayer = true
    effect.layer?.cornerRadius = 32
    effect.layer?.cornerCurve = .continuous
    effect.layer?.masksToBounds = true
    return effect
  }
  func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

struct TraySetup: View {
  let controller: TrayController
  let library: Library
  @Environment(\.openWindow) var openWindow
  var body: some View {
    Color.clear.onAppear {
      controller.install(library) {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
      }
    }
  }
}

private final class GlassPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}

@MainActor final class TrayController: NSObject, ObservableObject, NSWindowDelegate {
  private var status: NSStatusItem?
  private var panel: GlassPanel?
  private var library: Library?
  private var openMain: (() -> Void)?
  func install(_ lib: Library, open: @escaping () -> Void) {
    library = lib
    openMain = open
    guard status == nil else { return }
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.image = NSImage(
      systemSymbolName: "mountain.2.fill", accessibilityDescription: "Vista")
    item.button?.image?.isTemplate = true
    item.button?.target = self
    item.button?.action = #selector(toggle)
    item.button?.toolTip = "Vista"
    status = item
  }
  private var gallery: NSWindow? {
    NSApp.windows.first {
      !($0 is NSPanel) && $0.title == "Vista" && ($0.isVisible || $0.isMiniaturized)
    }
  }
  func closeGallery() {
    hide()
    gallery?.performClose(nil)
  }
  func showGallery() {
    hide()
    if let window = gallery {
      if window.isMiniaturized { window.deminiaturize(nil) }
      window.makeKeyAndOrderFront(nil)
      NSApp.activate(ignoringOtherApps: true)
    } else {
      openMain?()
    }
  }
  @objc func toggle() {
    if panel?.isVisible == true {
      hide()
      return
    }
    guard let button = status?.button, let anchor = button.window, let library else { return }
    let frame = anchor.convertToScreen(button.convert(button.bounds, to: nil))
    guard let screen = anchor.screen ?? NSScreen.main else { return }
    let host = NSHostingView(
      rootView: Tray(showMain: { [weak self] in
        self?.showGallery()
      }).environmentObject(library).fixedSize())
    let size = host.fittingSize
    let area = screen.visibleFrame
    let x = max(area.minX + 8, min(frame.midX - size.width / 2, area.maxX - size.width - 8))
    let y = min(frame.minY, area.maxY) - size.height - 5
    let rect = NSRect(origin: NSPoint(x: x.rounded(), y: y.rounded()), size: size)
    let win = GlassPanel(
      contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    win.title = "Vista Wallpapers"
    win.isOpaque = false
    win.backgroundColor = .clear
    win.hasShadow = true
    win.hidesOnDeactivate = false
    win.isReleasedWhenClosed = false
    win.level = .popUpMenu
    win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    win.contentView = host
    win.delegate = self
    panel = win
    win.makeKeyAndOrderFront(nil)
    win.invalidateShadow()
  }
  private func hide() {
    panel?.delegate = nil
    panel?.orderOut(nil)
    panel = nil
  }
  func windowDidResignKey(_ notification: Notification) {
    guard let p = notification.object as? NSWindow, p === panel else { return }
    DispatchQueue.main.async { [weak self, weak p] in
      guard let self, let p, self.panel === p, !p.isKeyWindow else { return }
      self.hide()
    }
  }
}
