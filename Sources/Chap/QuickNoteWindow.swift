import AppKit
import SwiftUI

/// 노치 상단 띠의 Quick Note 아이콘이 여는 메모 창. 열 때마다 노치 바로 아래에 붙어서 뜨고,
/// 그다음엔 자유롭게 옮길 수 있다. 크기는 기억한다. 노치를 닫아도 다른 창 위에 떠 있다.
/// 창이 열려 있을 때 다시 열면(⌥N·아이콘·메뉴) 그 창을 노치 아래 가운데로 되돌려 앞으로 가져온다 (편집기는 언제나 하나다).
enum QuickNoteWindow {
    private static var window: NSWindow?
    private static var closeObserver: NSObjectProtocol?
    private static var escapeMonitor: Any?

    static let defaultSize = NSSize(width: 420, height: 320)
    /// 가장 좁아도 헤더의 페이지 색 점 일곱 개와 도구 버튼이 한 줄에 들어간다.
    static let minimumSize = NSSize(width: 280, height: 180)
    private static let autosaveName = "ChapQuickNoteWindow"

    static var isOpen: Bool { window?.isVisible ?? false }

    /// `previewText`는 렌더·창 동작 테스트용이다. 값이 있으면 실제 Quick Note 저장소를 읽거나 쓰지 않는다.
    /// 테스트는 `frameAutosaveName: nil`도 넘겨 실제 Chap 창 크기 설정을 건드리지 않는다.
    static func show(
        previewText: String? = nil, frameAutosaveName: String? = autosaveName
    ) {
        if let window {
            // 옮겨 둔 창도 처음 열 때처럼 노치 아래 가운데로 돌아온다(크기는 그대로). 이미 그 자리면 움직이지 않는다.
            let origin = underNotchOrigin(for: window)
            if window.frame.origin != origin {
                var frame = window.frame
                frame.origin = origin
                window.setFrame(
                    frame, display: true,
                    animate: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
            }
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }
        let hosting = NSHostingController(
            rootView: QuickNoteWindowContent(
                previewText: previewText, onClose: { Self.window?.close() })
        )
        // 창 크기는 사용자가 정한다. SwiftUI 내용이 창을 되돌려 키우지 않게 한다.
        hosting.sizingOptions = []
        let window = QuickNoteNSWindow(contentViewController: hosting)
        window.title = "Quick Note"
        // 겉은 Chap이 전부 그린다. AppKit은 리사이즈·키 포커스·프레임 저장만 맡는다.
        window.styleMask = [.borderless, .resizable]
        window.isMovableByWindowBackground = false
        // 둥근 모서리 밖은 투명하게 두고, 그림자는 카드 모양(알파)을 따라가게 한다.
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentMinSize = minimumSize
        window.setContentSize(defaultSize)
        // 지난번 크기만 되살리고, 자리는 늘 노치 아래에서 시작한다. autosave 이름을 먼저 달아야
        // 이름을 다는 순간 저장된 프레임이 다시 적용돼 자리가 덮이는 일이 없다.
        if let frameAutosaveName {
            window.setFrameAutosaveName(frameAutosaveName)
            window.setFrameUsingName(frameAutosaveName)
        }
        placeUnderNotch(window)

        closeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { _ in
            // 창을 닫기 직전 남은 입력을 저장하고, 다음에 열 때 최신 내용을 다시 읽도록 버린다.
            NotificationCenter.default.post(name: NotchQuickNoteView.flushRequest, object: nil)
            if let closeObserver { NotificationCenter.default.removeObserver(closeObserver) }
            closeObserver = nil
            if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor) }
            escapeMonitor = nil
            Self.window = nil
        }
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handleKeyDown(event)
        }
        Self.window = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        // 첫 레이아웃이 끝난 뒤 둥근 카드 모양으로 그림자를 다시 잡는다.
        DispatchQueue.main.async { window.invalidateShadow() }
    }

    /// Esc로 창을 닫고, ⌘1–⌘7로 페이지를 바꾼다. 메모 상자에서 타이핑 중이어도(TextEditor가 먹기 전에) 받는다.
    /// 닫힘 경로가 하나라 `willClose`의 flush가 마지막 입력을 그대로 저장한다.
    /// - Returns: 삼켰으면 nil, 아니면 그대로 흘려보낼 이벤트.
    static func handleKeyDown(_ event: NSEvent) -> NSEvent? {
        guard let open = window, event.window === open else { return event }
        if event.keyCode == 53 {
            open.close()
            return nil
        }
        if let page = pageShortcut(event) {
            NotificationCenter.default.post(
                name: NotchQuickNoteView.selectPageRequest, object: page)
            return nil
        }
        return event
    }

    /// ⌘ 하나만 누른 채 1–7이면 그 페이지 번호. 다른 수식키가 섞이면(⌘⇧1 등) 흘려보낸다.
    static func pageShortcut(_ event: NSEvent) -> Int? {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            .subtracting([.capsLock, .numericPad, .function])
        guard modifiers == .command, let characters = event.charactersIgnoringModifiers,
            let page = Int(characters), (1...QuickNoteStore.pageCount).contains(page)
        else { return nil }
        return page
    }

    /// 창 윗변을 노치 아랫변에 붙이고 노치 가운데에 맞춘다. 노치 화면이 없으면 커서 화면 가운데.
    private static func placeUnderNotch(_ window: NSWindow) {
        window.setFrameOrigin(underNotchOrigin(for: window))
    }

    /// 노치 아래 가운데 자리. 노치 화면이 없으면 커서 화면 가운데.
    private static func underNotchOrigin(for window: NSWindow) -> NSPoint {
        let size = window.frame.size
        if let screen = NotchLauncherController.notchScreen() {
            return QuickNotePlacement.origin(
                windowSize: size,
                notchRect: NotchLauncherController.notchRect(on: screen),
                visibleFrame: screen.visibleFrame)
        }
        let mouse = NSEvent.mouseLocation
        guard
            let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) })
                ?? NSScreen.main
        else {
            return window.frame.origin
        }
        let visible = screen.visibleFrame
        return NSPoint(
            x: (visible.midX - size.width / 2).rounded(),
            y: (visible.midY - size.height / 2).rounded())
    }
}

/// Quick Note의 불투명 custom card. AppKit titlebar 대신 Chap 헤더·닫기·드래그 영역을 쓴다.
struct QuickNoteWindowContent: View {
    static let chromeHeight: CGFloat = 36

    /// 시스템 창과 같은 모서리. macOS 26의 창은 더 둥글고, 그 이전은 10pt다.
    /// `.continuous`(스퀴클)라 원호가 직선에 매끄럽게 이어진다.
    static var cornerRadius: CGFloat {
        if #available(macOS 26, *) { return 16 }
        return 10
    }

    private static let palette = NotchWidgetPalette(
        primary: .primary, secondary: .secondary, accent: DS.accent,
        accentText: DS.accentText, heading: .secondary,
        textShadowOpacity: 0, hoverBackground: Color.primary.opacity(0.08),
        subtleSurface: Color.primary.opacity(0.12))

    /// 오프스크린 렌더만 실제 메모를 읽지 않도록 넣는 고정 문구.
    var previewText: String? = nil
    /// 실제 창의 × 버튼. nil이면 렌더 프리뷰라 닫기 버튼은 눌리지 않는다.
    var onClose: (() -> Void)?

    var body: some View {
        GeometryReader { geo in
            NotchQuickNoteView(
                palette: Self.palette,
                bodyHeight: max(geo.size.height - Self.chromeHeight - 15, 80),
                focusesOnAppear: true,
                toolbarHeight: Self.chromeHeight,
                showsToolbarDivider: true,
                previewText: previewText,
                onClose: onClose
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        // Glass가 아닌 불투명 card surface라 Light/Dark에서 메모와 헤더 대비가 흔들리지 않는다.
        .background(DS.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        // 시스템 창처럼 아주 옅은 테두리로 밝은 배경 위에서도 카드 윤곽이 보이게 한다.
        .overlay(
            RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
        )
        .frame(
            minWidth: QuickNoteWindow.minimumSize.width,
            minHeight: QuickNoteWindow.minimumSize.height)
    }
}

/// Quick Note 창. 표시 프로토콜로 메모 뷰가 이 창이 key를 잃는 순간을 알아본다.
/// borderless 창은 기본으로 key가 되지 못한다. 그러면 타이핑과 Esc가 이 창에 오지 않으므로 허용한다.
final class QuickNoteNSWindow: NSWindow, QuickNoteWindowPanelMarker {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    /// 다시 열 때 노치 아래로 돌아오는 움직임. 크기가 그대로라 AppKit 기본값은 0초라서 짧게 정해 준다.
    override func animationResizeTime(_ newFrame: NSRect) -> TimeInterval { 0.18 }
}

/// borderless Quick Note의 빈 헤더를 AppKit 창 드래그 영역으로 만든다.
/// SwiftUI 버튼 위가 아니라 background에만 놓여 Copy·Backups·× 입력은 그대로 버튼이 받는다.
struct QuickNoteHeaderDragRegion: NSViewRepresentable {
    func makeNSView(context: Context) -> HeaderDragView { HeaderDragView() }
    func updateNSView(_ nsView: HeaderDragView, context: Context) {}

    final class HeaderDragView: NSView {
        override func mouseDown(with event: NSEvent) {
            guard let window else { return }
            let initialMouseLocation = NSEvent.mouseLocation
            let initialOrigin = window.frame.origin
            while let next = window.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
                guard next.type != .leftMouseUp else { break }
                let location = NSEvent.mouseLocation
                window.setFrameOrigin(
                    NSPoint(
                        x: initialOrigin.x + location.x - initialMouseLocation.x,
                        y: initialOrigin.y + location.y - initialMouseLocation.y))
            }
        }
    }
}
