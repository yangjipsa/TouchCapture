# TouchCapture

[English](README.md) · **한국어**

윈도우 캡처 도구처럼 쓰는 작은 맥용 캡처 앱입니다.
**⌘⇧2** 를 누르고 영역을 드래그한 뒤 펜으로 표시하면, 이미 클립보드에 들어가 있어서 바로 붙여넣을 수 있습니다.

![TouchCapture 편집 창](docs/screenshot.png)

## 기능

- **단축키 하나**: 어느 앱에서든 ⌘⇧2 (메뉴바에 상주, Dock 아이콘 없음)
- **영역 또는 창**: 드래그로 영역, 스페이스를 누르면 창 하나 선택
- **표시 도구**: 펜·형광펜·사각형·화살표, 색 6가지, 굵기 3단계
- **자동 복사**: 한 획 그릴 때마다 클립보드(PNG + TIFF)가 갱신되어 바로 ⌘V
- **편집 창은 하나**: 새로 캡처하면 이전 창은 닫히고 그 자리에 새 캡처가 뜸
- **PNG 저장**: 파일이 필요할 때 ⌘S
- **로그인 시 자동 실행**(선택, 메뉴바 아이콘에서)

정지 화면 캡처만 합니다(영상 녹화 없음).

## 필요한 것

- macOS 15 이상
- 빌드하려면 Xcode **Command Line Tools** (Xcode 전체는 필요 없음) — `xcode-select --install`

## 설치

### 내려받기 (가장 쉬움)

1. [Releases](https://github.com/yangjipsa/TouchCapture/releases/latest)에서 `TouchCapture-x.y.z-macOS-arm64.zip` 을 내려받아 압축을 풉니다.
2. `TouchCapture.app` 을 **응용 프로그램** 폴더로 옮깁니다.
3. Apple 공증을 받지 않은 앱이라, 처음 열기 전에 터미널에서 한 번 실행합니다.

```sh
xattr -dr com.apple.quarantine /Applications/TouchCapture.app
```

내려받기 파일은 Apple 칩 맥(M1 이상)용입니다. Intel 맥은 소스로 빌드하세요.

### 소스로 빌드

```sh
git clone https://github.com/yangjipsa/TouchCapture.git
cd TouchCapture
./scripts/build_app.sh --install     # 빌드 후 /Applications 에 복사
open /Applications/TouchCapture.app
```

### 처음 실행: 화면 기록 허용

처음 실행하면 권한을 묻습니다.
**시스템 설정 → 개인정보 보호 및 보안 → 화면 및 시스템 오디오 녹음**에서 **TouchCapture** 를 켜고,
메뉴바 아이콘에서 종료했다가 다시 실행하세요. 허용하지 않으면 바탕화면만 찍힙니다.

### 다른 맥으로 옮기기

`build/TouchCapture.app` 을 다른 맥(Apple 칩, macOS 15 이상)의 응용 프로그램 폴더로 복사하면 됩니다.
임시 서명이라 "손상되었다"·"확인되지 않은 개발자" 경고가 뜨면 터미널에서 한 번 실행하세요.

```sh
xattr -dr com.apple.quarantine /Applications/TouchCapture.app
```

## 사용법

1. **⌘⇧2** 를 누르고 캡처할 곳을 드래그합니다. (스페이스: 창 선택 · Esc: 취소)
2. 편집 창에서 표시합니다.
3. 원하는 곳에 **⌘V** 로 붙여넣습니다. 표시한 그림이 이미 복사되어 있습니다.
4. 파일이 필요하면 **⌘S** 로 PNG 저장, 다 쓰면 **Esc** 로 닫습니다.

| 키 | 동작 |
|---|---|
| ⌘⇧2 | 영역 캡처(어느 앱에서든) |
| 1 · 2 · 3 · 4 | 펜 · 형광펜 · 사각형 · 화살표 |
| 그리면서 ⇧ | 수평·수직 직선(펜·형광펜) |
| ⌘Z / ⌘⇧Z | 실행 취소 / 다시 실행 |
| ⌘C | 다시 복사 |
| ⌘S | PNG 로 저장 |
| Esc / ⌘W | 편집 창 닫기 |

메뉴바 아이콘(가위): **영역 캡처**, **로그인 시 자동 실행**, **종료**.

## 문제 해결

| 증상 | 해결 |
|---|---|
| 바탕화면만 찍힘 | 화면 기록을 허용하고(위 참고) 앱을 다시 실행 |
| ⌘⇧2 가 안 먹음 | 다른 앱이 ⌘⇧2 를 쓰고 있을 수 있음. 그 앱을 끄거나 메뉴바 아이콘 사용 |
| "로그인 시 자동 실행"이 안 됨 | 앱이 `/Applications` 에 있어야 함 |

## 빌드와 검사

```sh
./scripts/build_app.sh                                     # → build/TouchCapture.app
build/TouchCapture.app/Contents/MacOS/TouchCapture --selftest
```

Swift + AppKit, Swift Package 로 만들었습니다. 전역 단축키는 Carbon `RegisterEventHotKey`
(손쉬운 사용 권한 불필요), 캡처는 시스템 `screencapture -i` 를 씁니다.

## 라이선스

[MIT](LICENSE)
