# TouchCapture

맥용 캡처 도구. 영역을 캡처하고 펜으로 표시하면 바로 클립보드에 들어갑니다.

## 사용법
1. `⌘⇧2` 를 누르고 캡처할 영역을 드래그합니다. (스페이스: 창 하나 선택, Esc: 취소)
2. 편집 창에서 펜·형광펜·사각형·화살표로 표시합니다. 숫자 1~4 로 도구를 바꿀 수 있습니다.
3. 표시할 때마다 결과가 클립보드에 들어가 있으니 원하는 곳에 `⌘V` 로 붙여넣습니다.
4. 파일이 필요하면 `⌘S` 로 PNG 저장, 다 쓰면 Esc 로 닫습니다.

메뉴바의 가위 아이콘에서 "로그인 시 자동 실행"을 켤 수 있습니다.

## 처음 실행할 때
시스템 설정 → 개인정보 보호 및 보안 → **화면 및 시스템 오디오 녹음**에서 TouchCapture 를 허용해야 합니다. 허용하지 않으면 바탕화면만 찍힙니다.

## 빌드
```
./scripts/build_app.sh            # build/TouchCapture.app
./scripts/build_app.sh --install  # /Applications 에 설치
build/TouchCapture.app/Contents/MacOS/TouchCapture --selftest
```
