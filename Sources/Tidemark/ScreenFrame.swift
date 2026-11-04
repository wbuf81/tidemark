import AppKit
import SwiftUI

/// Hands a slot's frame, in screen points, to its click.
final class ScreenFrameBox: ObservableObject {
    weak var view: NSView?

    var screenRect: CGRect {
        guard let view, let window = view.window else { return .zero }
        return window.convertToScreen(view.convert(view.bounds, to: nil))
    }
}

/// Only reports a frame: clicks and right clicks go to what is drawn over or under it, never to this view.
private final class FrameReaderView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

struct ScreenFrameReader: NSViewRepresentable {
    let box: ScreenFrameBox

    func makeNSView(context: Context) -> NSView {
        let view = FrameReaderView()
        box.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) { box.view = view }
}
