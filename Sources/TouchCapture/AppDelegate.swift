import AppKit
import Carbon.HIToolbox
import ServiceManagement

/// 메뉴바에 상주하면서 ⌘⇧2 로 영역 캡처 → 편집 창을 띄운다.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var hotKey: HotKey?
    /// 편집 창은 하나만 둔다. 새로 캡처하면 이전 창은 닫히고 그 자리에 새 창이 뜬다.
    private var editor: EditorWindowController?
    private var capturing = false
    private let loginItem = NSMenuItem(title: "로그인 시 자동 실행", action: #selector(toggleLoginItem), keyEquivalent: "")

    /// 명령행 옵션으로 받은 파일을 바로 편집(검증·스크린샷용).
    var startupAction: (() -> Void)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = makeMainMenu()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "scissors", accessibilityDescription: "TouchCapture")
        let menu = NSMenu()
        menu.delegate = self
        let capture = NSMenuItem(title: "영역 캡처", action: #selector(startCapture), keyEquivalent: "2")
        capture.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(capture)
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "TouchCapture 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        for item in menu.items where item.action != #selector(NSApplication.terminate(_:)) { item.target = self }
        statusItem.menu = menu

        hotKey = HotKey(keyCode: kVK_ANSI_2, modifiers: cmdKey | shiftKey) { [weak self] in self?.startCapture() }
        if hotKey == nil { NSLog("TouchCapture: ⌘⇧2 단축키 등록 실패(다른 앱이 사용 중일 수 있음)") }

        if let startupAction {
            startupAction()
        } else if !CGPreflightScreenCaptureAccess() {
            // 처음 실행: 화면 기록 권한 요청(시스템 설정에 TouchCapture 항목이 생긴다)
            CGRequestScreenCaptureAccess()
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func toggleLoginItem() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.informativeText = "앱이 /Applications 에 설치돼 있어야 합니다. (\(error.localizedDescription))"
            NSApp.activate()
            alert.runModal()
        }
    }

    // MARK: 캡처

    /// 시스템 screencapture 의 영역 선택(스페이스: 창 선택, Esc: 취소)을 쓰고 결과를 편집 창으로 연다.
    @objc func startCapture() {
        guard !capturing else { return }
        capturing = true
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("touchcapture-\(UUID().uuidString).png")
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        p.arguments = ["-i", "-x", "-o", url.path]  // 대화식, 소리 없음, 창 그림자 없음
        p.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async {
                self?.capturing = false
                defer { try? FileManager.default.removeItem(at: url) }
                guard FileManager.default.fileExists(atPath: url.path) else { return } // Esc 로 취소
                self?.openEditor(fileURL: url)
            }
        }
        do {
            try p.run()
        } catch {
            capturing = false
            NSLog("TouchCapture: screencapture 실행 실패 \(error)")
        }
    }

    @discardableResult
    func openEditor(fileURL: URL) -> EditorWindowController? {
        guard let rep = NSImageRep(contentsOf: fileURL) as? NSBitmapImageRep,
              let cg = rep.cgImage else { return nil }
        // rep.size 는 DPI 를 반영한 포인트 크기(레티나 캡처면 픽셀의 1/2)
        let new = EditorWindowController(image: cg, pointSize: rep.size)
        new.onClose = { [weak self] e in
            DispatchQueue.main.async { if self?.editor === e { self?.editor = nil } }
        }
        if let old = editor, let oldWindow = old.window, let window = new.window {
            // 이전 창 왼쪽 위 위치를 이어받는다(화면 밖으로 나가지 않게 보정)
            window.setFrameTopLeftPoint(CGPoint(x: oldWindow.frame.minX, y: oldWindow.frame.maxY))
            window.setFrame(window.constrainFrameRect(window.frame, to: oldWindow.screen), display: false)
            old.onClose = nil
            old.close()
        }
        editor = new
        new.show()
        return new
    }

    // MARK: 메뉴 (메뉴바 앱이라 화면에 안 보이지만 ⌘C·⌘S·⌘Z 단축키를 받는다)

    private func makeMainMenu() -> NSMenu {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "TouchCapture 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "파일")
        fileMenu.addItem(NSMenuItem(title: "저장…", action: #selector(EditorWindowController.saveDocument(_:)), keyEquivalent: "s"))
        fileMenu.addItem(NSMenuItem(title: "닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "편집")
        editMenu.addItem(NSMenuItem(title: "실행 취소", action: #selector(EditorWindowController.undoMark(_:)), keyEquivalent: "z"))
        let redo = NSMenuItem(title: "다시 실행", action: #selector(EditorWindowController.redoMark(_:)), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(redo)
        editMenu.addItem(NSMenuItem(title: "복사", action: #selector(EditorWindowController.copy(_:)), keyEquivalent: "c"))
        editItem.submenu = editMenu
        main.addItem(editItem)
        return main
    }
}
