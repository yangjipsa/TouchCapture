import AppKit

// 사용법
//   TouchCapture                                  메뉴바 상주, ⌘⇧2 로 캡처
//   TouchCapture --edit <png> [--demo] [--no-copy] [--snapshot <out.png>]
//                                                 파일을 바로 편집 창으로 연다(검증용).
//                                                 --demo: 예시 표시를 그려 넣음, --no-copy: 클립보드에 넣지 않음
//                                                 --twice: 한 번 더 열어 창 교체 확인
//                                                 --marks <json>: 표시를 파일에서 읽어 그림(README 화면용)
//                                                 --snapshot: 창 내용을 PNG 로 저장하고 종료(클립보드 안 씀)
//   TouchCapture --selftest                       화면 없이 그리기·합성·클립보드를 검사

let args = CommandLine.arguments
func argValue(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    return args[i + 1]
}

if args.contains("--selftest") {
    exit(SelfTest.run() ? 0 : 1)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate

if let path = argValue("--edit") {
    if args.contains("--snapshot") || args.contains("--no-copy") { EditorWindowController.autoCopy = false }
    delegate.startupAction = {
        guard let editor = delegate.openEditor(fileURL: URL(fileURLWithPath: path)) else {
            FileHandle.standardError.write("열 수 없음: \(path)\n".data(using: .utf8)!)
            exit(1)
        }
        if args.contains("--demo") { SelfTest.addDemoMarks(to: editor) }
        if let m = argValue("--marks") { SelfTest.addMarks(from: URL(fileURLWithPath: m), to: editor) }
        // --twice: 같은 파일을 한 번 더 열어 창이 하나로 교체되는지 확인
        if args.contains("--twice") { delegate.openEditor(fileURL: URL(fileURLWithPath: path)) }
        if let out = argValue("--snapshot") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                SelfTest.snapshot(editor: editor, to: out)
                exit(0)
            }
        }
    }
}

app.run()
