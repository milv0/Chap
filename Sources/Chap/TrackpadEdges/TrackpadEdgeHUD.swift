import AppKit
import SwiftUI

/// 가장자리로 음량·밝기를 바꾸는 동안 노치 바로 아래에 뜨는 작은 막대. 클릭을 받지 않고,
/// 손을 떼면 잠깐 뒤 사라진다. 메인 스레드에서만 부른다.
final class TrackpadEdgeHUD {
    private final class Model: ObservableObject {
        @Published var action: TrackpadEdgeAction = .volume
        @Published var value: Double = 0
    }

    private static let size = CGSize(width: 200, height: 36)
    private static let hideDelay: TimeInterval = 0.9

    private let model = Model()
    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?

    func show(_ action: TrackpadEdgeAction, value: Double) {
        model.action = action
        model.value = value
        hideWork?.cancel()
        hideWork = nil
        let panel = panel ?? makePanel()
        self.panel = panel
        if let frame = Self.frame() { panel.setFrame(frame, display: false) }
        if !panel.isVisible || panel.alphaValue < 1 {
            panel.alphaValue = 1
            panel.orderFrontRegardless()
        }
    }

    /// 손을 뗀 뒤 잠깐 두었다 사라진다.
    func scheduleHide() {
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let panel = self?.panel else { return }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                panel.animator().alphaValue = 0
            } completionHandler: {
                panel.orderOut(nil)
            }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.hideDelay, execute: work)
    }

    func hideNow() {
        hideWork?.cancel()
        hideWork = nil
        panel?.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: CGRect(origin: .zero, size: Self.size),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = NSHostingView(rootView: LevelBar(model: model))
        return panel
    }

    /// 내장 화면(없으면 주 화면) 위쪽 가운데, 메뉴 막대·노치 바로 아래.
    private static func frame() -> CGRect? {
        let screen = NSScreen.screens.first { $0.hasNotch } ?? NSScreen.main
        guard let screen else { return nil }
        let top = screen.frame.maxY - max(screen.safeAreaInsets.top, NSStatusBar.system.thickness)
        return CGRect(
            x: screen.frame.midX - size.width / 2, y: top - 10 - size.height,
            width: size.width, height: size.height)
    }

    private struct LevelBar: View {
        @ObservedObject var model: Model

        private var symbol: String {
            switch model.action {
            case .brightness: return "sun.max.fill"
            case .volume, .off:
                return model.value == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill"
            }
        }

        var body: some View {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 18)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.15))
                        Capsule().fill(DS.accent)
                            .frame(width: proxy.size.width * model.value)
                    }
                }
                .frame(height: 5)
            }
            .padding(.horizontal, 14)
            .frame(width: TrackpadEdgeHUD.size.width, height: TrackpadEdgeHUD.size.height)
            .background(.regularMaterial, in: Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(model.action.title)
            .accessibilityValue("\(Int((model.value * 100).rounded())) percent")
        }
    }
}
