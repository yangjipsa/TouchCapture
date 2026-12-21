# TouchCapture

윈도 캡처 도구처럼 쓰는 macOS 메뉴바 앱 (AppKit, Swift Package). [REA] ProgramDesigner 리드가 관리.

- 흐름: `⌘⇧2` → 영역 드래그(시스템 `screencapture -i`, 스페이스로 창 선택, Esc 취소) → 편집 창 → 그릴 때마다 클립보드에 자동 복사.
- 편집 창은 하나만(윈도 캡처 도구처럼). 새로 캡처하면 이전 창은 닫히고 같은 자리에 새 창이 뜬다(사용자 요청 2026-11-12).
- 도구: 펜·형광펜·사각형·화살표(숫자 1~4), 색 6개, 굵기 3단계, 실행 취소 `⌘Z`/다시 `⌘⇧Z`, 복사 `⌘C`, PNG 저장 `⌘S`, 닫기 Esc/`⌘W`. 펜·형광펜은 ⇧ 누르면 수평·수직 직선.
- 메뉴바 가위 아이콘 메뉴: 영역 캡처, 로그인 시 자동 실행(SMAppService, /Applications 설치본에서), 종료.
- 범위: 정지 이미지 캡처·표시·복사·저장만. 영상 캡처는 넣지 않는다(사용자 결정 2026-11-12).
- 빌드: `./scripts/build_app.sh` (Xcode 없음, Command Line Tools 만). 설치: `./scripts/build_app.sh --install`.
- 검증: `build/TouchCapture.app/Contents/MacOS/TouchCapture --selftest` 가 전부 통과해야 한다. 사용자 클립보드는 건드리지 않는다.
- 화면 확인: `open -n build/TouchCapture.app --args --edit <png> --demo --no-copy` 로 띄운 뒤 `screencapture -l <창ID>` 로 캡처. (`--snapshot` 은 툴바가 제대로 안 그려져 캔버스 확인용으로만.)
- 서명: 인증서가 없어 ad-hoc 서명. 요구사항을 `identifier "kr.touchlabs.touchcapture"` 로 고정해 재빌드해도 화면 기록 권한이 유지되게 했다.
- 전역 단축키는 Carbon `RegisterEventHotKey` (손쉬운 사용 권한 불필요).
- 원격: `origin` = GitHub 공개 저장소 https://github.com/yangjipsa/TouchCapture (2026-12-21 공개), `nas` = NAS Gitea. 커밋하면 둘 다 push. 공개 저장소라 개인 경로·NAS 주소·키를 넣지 않는다.
