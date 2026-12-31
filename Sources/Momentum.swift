import AppKit
import SwiftUI

// Attach inside a vertical scroll view. Touch gestures keep their system momentum.
struct Momentum: NSViewRepresentable {
  func makeNSView(context: Context) -> WheelDriver { WheelDriver() }
  func updateNSView(_ view: WheelDriver, context: Context) {}
  static func dismantleNSView(_ view: WheelDriver, coordinator: ()) { view.detach() }
}

final class WheelDriver: NSView {
  private var monitor: Any?
  private var timer: Timer?
  private var remainder = 0.0
  private var last = 0.0
  private var fraction = 0.0
  private var velocity = 0.0
  private var sampleTime = 0.0
  private var fallback: Task<Void, Never>?
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    detach()
    guard window != nil else { return }
    monitor = NSEvent.addLocalMonitorForEvents(matching: [
      .scrollWheel, .leftMouseDown, .rightMouseDown, .keyDown,
    ]) { [weak self] event in
      guard let self else { return event }
      if self.consume(event) { return nil }
      return event
    }
  }
  func detach() {
    if let monitor { NSEvent.removeMonitor(monitor) }
    monitor = nil
    stop()
  }
  func stop() {
    fallback?.cancel()
    fallback = nil
    timer?.invalidate()
    timer = nil
    remainder = 0
    fraction = 0
  }
  private func consume(_ event: NSEvent) -> Bool {
    guard event.type == .scrollWheel, window === event.window,
      !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
      event.modifierFlags.intersection([.control, .command, .shift, .option]).isEmpty,
      let scroll = enclosingScrollView, let doc = scroll.documentView,
      doc.bounds.height > scroll.contentView.bounds.height,
      scroll.bounds.contains(scroll.convert(event.locationInWindow, from: nil)),
      !isHiddenOrHasHiddenAncestor
    else {
      stop()
      return false
    }
    if !event.momentumPhase.isEmpty {
      stop()
      velocity = 0
      return false
    }
    if !event.phase.isEmpty {
      stop()
      if event.phase.contains(.began) {
        velocity = 0
        sampleTime = 0
      }
      if event.phase.contains(.ended) {
        let v = velocity
        velocity = 0
        if abs(v) > 110 && event.timestamp - sampleTime < 0.08 {
          // Some pointing devices end a gesture without delivering inertial events.
          fallback = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(32))
            guard !Task.isCancelled, let self, let scroll = self.enclosingScrollView else { return }
            self.impulse(max(-290, min(290, v * 0.10)), scroll: scroll)
          }
        }
      } else if event.phase.contains(.changed) {
        let dt = event.timestamp - sampleTime
        let v =
          abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX)
          ? -event.scrollingDeltaY / max(0.008, min(0.033, dt)) : 0
        velocity = dt > 0.075 || v * velocity < 0 ? v : 0.46 * velocity + 0.54 * v
        sampleTime = event.timestamp
      }
      return false
    }
    guard abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) else { return false }
    impulse(-event.scrollingDeltaY * (event.hasPreciseScrollingDeltas ? 1.0 : 46.0), scroll: scroll)
    return true
  }
  func impulse(_ d: Double, scroll: NSScrollView) {
    if remainder * d < 0 {
      remainder = 0
      fraction = 0
    }
    let cap = max(520.0, scroll.bounds.height * 1.6)
    remainder = max(-cap, min(cap, remainder + d))
    if timer == nil {
      last = CACurrentMediaTime()
      let t = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] t in
        MainActor.assumeIsolated {
          guard let self else {
            t.invalidate()
            return
          }
          self.advance()
        }
      }
      timer = t
      RunLoop.main.add(t, forMode: .common)
    }
  }
  func advance() {
    guard let scroll = enclosingScrollView, let doc = scroll.documentView, window?.isVisible == true
    else {
      stop()
      return
    }
    let now = CACurrentMediaTime()
    let dt = min(0.05, now - last)
    last = now
    let change = remainder * (1 - exp(-dt / 0.115))
    remainder -= change
    fraction += change
    let step = fraction.rounded()
    fraction -= step
    let clip = scroll.contentView
    let old = clip.bounds.origin
    var target = clip.bounds
    target.origin.y += doc.isFlipped ? step : -step
    let point = clip.constrainBoundsRect(target).origin
    if point.y != old.y {
      clip.scroll(to: point)
      scroll.reflectScrolledClipView(clip)
    } else if step != 0 {
      stop()
      return
    }
    if abs(remainder) < 0.42 { stop() }
  }
}
