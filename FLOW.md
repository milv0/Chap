# Chap Runtime Flow

이 문서는 **"실행 시점에 무엇이 어떤 순서로 일어나는가"** 만 다룬다.

| 알고 싶은 것 | 볼 문서 |
| --- | --- |
| 파일/폴더 구조, 기능 목록, 사용 API | `ARCHITECTURE.txt` |
| 실행 순서, 분기, 스레드, 타임아웃, 판정 기준 | 이 문서 |
| 코딩 규약, 테스트 규약, 커밋 규약 | `.harness/shared/rules/` |

코드 참조는 줄 번호가 아니라 `File.swift › symbol()` 형식을 쓴다 (줄 번호는 쉽게 낡는다).

---

## 0. 읽는 순서 (LLM 권장)

1. §1 불변 규칙 — 이걸 깨는 변경은 과거 회귀 재발이다
2. §5 사이트 실행 공통 흐름 — 앱의 핵심 경로
3. 고치려는 런처만 §7에서 골라 읽기
4. §12 알려진 이슈 — "이미 아는 문제"를 새 버그로 오진하지 않기 위해

---

## 1. 불변 규칙 (Invariants)

- **Config forward compatibility (2.7.0 regression)**: every enum read from `~/.chap.json` must decode tolerantly (unknown value → default), so one new value can never reject the whole file. If decoding still fails, `ConfigStore.load` writes the original bytes to `~/.chap.json.unreadable-<time>` before Chap runs on defaults, because later saves rotate `.bak` and would otherwise erase the user's real settings.

깨면 과거에 실제로 발생했던 문제가 재발한다. 변경 전 반드시 확인한다.

| # | 규칙 | 깨질 때 생기는 문제 |
| --- | --- | --- |
| I1 | 리사이즈 대상은 **baseline 대비 새 창 1개**, 없으면 **focused 창 1개**. 절대 "앱의 모든 창"이 아니다 | 사용자가 작업 중인 기존 창들이 한꺼번에 튄다 |
| I2 | 성공 판정은 AX set 반환값이 아니라 **readback 비교** (tolerance 4px) | 앱이 최소 크기로 클램프해도 성공으로 기록됨 |
| I3 | baseline 스냅샷이 빈 배열이면 재시도한다 (5회 × 30ms) | 기존 창이 "새 창"으로 오인돼 리사이즈됨 |
| I4 | Chrome은 `Process` 실행까지 **단일 serial queue 안에서** 수행 | 연속 실행 시 요청과 창이 뒤섞여 엉뚱한 창이 리사이즈됨 |
| I5 | 일반 Launchable의 창 위치(x, y)는 config에 저장하지 않고 중앙 배치 | 절대 좌표를 재사용하면 화면 구성이 바뀐 뒤 창이 화면 밖에 생성됨 |
| I6 | shortcut 정규화(`sanitizedShortcuts`)는 **UI 저장 / config load / import 3경로 전부** 통과하고, load에서 바뀐 값은 즉시 저장 | 손으로 편집한 `~/.chap.json`의 다글자·중복·예약키가 런타임이나 다음 실행에 새어 든다 |
| I7 | `.` 와 `,` 는 예약 단축키 (⌥. 메뉴, ⌥, 설정) | 전역 단축키 충돌 |
| I8 | `ResizeLogger`는 `#if DEBUG` 전용 | 최종 사용자 기기에 "무엇을 언제 열었는지" 이력이 쌓인다 |
| I9 | 사용자 데이터(이름·URL·경로)는 `privacy: .private` | 통합 로그에 평문 유출 |
| I10 | 같은 앱 연속 실행 시 **최신 관찰만 유효** (`ResizeObservationRegistry` token) | 이전 AXObserver가 Office grace 20초 동안 남아 중복 스캔 |
| I11 | `GuideWindow.dismiss(token)`은 토큰이 현재일 때만 자기 창을 닫는다 | 연속 실행 시 유령 가이드 창이 남는다 |
| I12 | 관리 창(Settings/QA/Welcome) 전부 닫히면 activation policy를 `.accessory`로 복원 | Dock 아이콘이 계속 남는다 |
| I13 | 글로벌 단축키는 `RegisterEventHotKey`로 **정확한 Option 조합만** 등록. 전체 keyDown event tap 금지 | Chap 메인 스레드 정체가 일반 키 입력 전달을 막는다 |
| I14 | URL 창 재사용은 해당 launchable이 **현재 Chap/Chrome 세션에서 직접 만든 window ID 1개**만 활성화·리사이즈. 사용자 탭 URL 검색과 focused 창 폴백은 금지 | 다른 Chrome 작업 창이 이동된다 |
| I15 | 노치 런처는 늘 켜져 있지만(2.31부터 끄는 설정 없음) 상태바 NSMenu를 대체하지 않는다. 메뉴·Option 단축키는 노치와 무관하게 늘 동작 | 노치 없는 Mac이나 노치 창이 막힌 상황에서 핵심 기능을 잃는다 |
| I16 | 노치 없는 화면에서는 상단에 **창을 띄우지 않는다**(hover는 마우스 위치 폴링, Drop 배지 없음) | 메뉴 막대를 가리고 그 자리의 클릭을 삼킨다 |
| I17 | Chap Drop 복사·삭제·폴더 스캔·썸네일 디코딩은 메인 스레드에서 실행하지 않는다 | 큰 파일/복잡한 Desktop에서 UI가 멈춘다 |
| I18 | Glass 상단 띠는 하드웨어 노치와 합쳐지는 순검정, 콘텐츠만 Liquid Glass. macOS 26 미만은 Custom 검정 폴백 | 노치 실루엣이 끊기거나 콘텐츠가 투명해진다 |
| I19 | Cover Screens는 **걷을 길을 반드시 둔다**: ⌥ 탭 + 아무 키 10연타. 해제 경로를 지우거나 조건부로 만들지 않는다 | 화면이 덮인 채 빠져나올 수 없다 |
| I20 | Cover Screens는 자체 전원 어써션을 들고 Keep Awake 상태를 보지 않는다 | Keep Awake가 끝나면 화면이 꺼져 가림막이 무의미해진다 |
| I21 | 최근 파일(다운로드·스크린샷)로 저절로 펼친 선반은 **저장하지 않는다**: `onCollapsedChange`/`saveCollapsedWidgets`를 부르지 않고 패널 `@State`(`autoExpanded`)에만 둔다 | 사용자가 접어 둔 설정이 지워져 늘 펼쳐진다 |
| I22 | 도커가 열려 있는 동안에는 저절로 **접지 않는다**(펼치기만). 10분이 지나거나 파일이 사라져도 다음에 열 때 접힌다 | 보고 있던 칸이 마우스 아래에서 사라지고 도커 폭이 흔들린다 |
| I23 | root `statusItem.menu`는 `menuWillOpen`부터 `menuDidClose`까지 교체하지 않는다. rebuild 요청은 닫힌 다음 main tick에 1회만 수행 | 열린 메뉴와 새 메뉴 참조가 갈라져 상태·동작이 어긋난다 |
| I24 | Drop 북마크의 볼륨 UUID가 현재 mount 목록에 없으면 참조를 숨기되 **삭제하지 않는다**. 다시 연결하면 재검사한다 | 외장 디스크를 뺐다는 이유만으로 Drop 항목을 영구 분실한다 |
| I25 | App launch의 AX baseline 캡처는 serial preparation queue에서 하고, 각 baseline 뒤 main에서 open 요청을 제출한 다음 다음 요청으로 간다 | 메인 UI가 멈추거나 연속 실행 baseline 순서가 뒤섞인다 |
| I26 | Center Window(⌥/)는 사용자가 누른 순간의 **맨 앞 앱 포커스 창 하나만** 옮긴다(I14의 예외는 이 기능뿐). 보통 창·Office 창만, 전체 화면·Dock으로 내린 창은 건드리지 않고, 크기는 화면보다 클 때만 줄인다(크기를 바꿀 수 없는 창은 자리만 옮긴다). AX는 전용 serial queue | 다른 창이 옮겨지거나, 응답 없는 앱이 메인 스레드를 막는다 |
| I27 | Trackpad Edge Controls의 비공개 트랙패드 콜백은 **값만 복사해** `com.mingyupark.Chap.trackpad-edges` 직렬 큐로 넘긴다. 판정·음량·밝기 읽고 쓰기는 그 큐에서만, main에는 HUD·진동·커서 고정만. 비공개 프레임워크를 못 불러오면 기능만 꺼지고 앱은 그대로 | 콜백 스레드에서 상태를 건드려 경합이 나거나, 초당 100번 가까운 프레임이 메인 스레드를 막는다. macOS가 바뀌어 심볼이 없을 때 앱이 죽는다 |
| I28 | 노치 활동(`NotchActivityController`)은 **노치가 있는 화면에서, 도커가 접혀 있고 가림막이 없을 때만** 창을 띄우고, 도커가 열리면(`onPanelShown`) 즉시 치운다. 음량·밝기·전원 알림은 클릭을 받지 않는다(`ignoresMouseEvents`), 창은 노치 높이만 차지한다 | 노치 없는 화면에서 메뉴 막대를 가리고(I16), 도커 검정 띠 위에 알림이 겹치거나, 메뉴 막대 클릭을 몇 초씩 삼킨다 |

---

## 2. 앱 시작 흐름

`main.swift` → `NSApplication` + Edit 메뉴만 구성 → `AppDelegate`.

`AppDelegate` 생성 시 `UpdateController`도 초기화된다. Sparkle 설정이 유효할 때만
updater를 시작하며, 내장 스케줄러가 사용자의 자동 확인 설정에 따라 24시간 간격으로 확인한다.
최신 버전이면 UI 없이 종료하고 업데이트가 있을 때만 Sparkle 기본 UI를 표시한다.
자동 다운로드·설치는 허용하지 않으며, 테스트 프로세스에서는 updater를 시작하지 않는다.

`AppDelegate › applicationDidFinishLaunching` 은 **순서가 의미를 갖는다**:

```
1. migrateConfigIfNeeded()      ~/.quickaccess.json → ~/.chap.json (신규 파일 없을 때만 move)
2. copyDefaultConfigIfNeeded()  파일이 없으면 ConfigStore.seedConfig 로 생성
3. loadConfig()                 읽기 → decode → shortcut 정규화 → display UUID 마이그레이션
4. stripLegacyConfigFields()    원본 JSON에 레거시 키가 남아 있으면 1회 덮어써 정리
5. applyLoginItem()             목표 상태와 다를 때만 SMAppService register/unregister
6. NSApp.setActivationPolicy(.accessory)
7. statusItem 생성 (28pt, 픽셀 물범)
8. keepAwake/chapTimer onEvent 연결 → Chrome reuse 설정 → buildMenu() (메뉴만) → configureGlobalHotKeys() → refreshNotchLauncher()
   → focusObservers 등록 (노치 Keep Awake·Timer 요청, Cover Screens 아이콘·변경, 선반 폴더 열기)
9. didChangeScreenParameters observer 150ms debounce 후 노치 화면·프레임 재계산
10. accessibilityController.start()    권한 확인 + 옵저버 등록 + 최초 시스템 프롬프트 예약
11. 0.5s 후 showWelcomeWindow()        UserDefaults "guideDisabled" 가 false일 때만
```

- 2가 3보다 먼저여야 첫 실행에서 빈 config로 로드되지 않는다.
- 4는 3 뒤여야 한다. decode→encode 과정에서 레거시 키가 탈락하므로, 로드된 `config`를 그대로 다시 써서 정리한다.
- 10의 시스템 프롬프트는 테스트 실행 중(`isRunningTests`)에는 뜨지 않는다.

---

## 3. 접근성 권한 상태 머신

상태: `unknown` → `granted` / `denied` (`AccessibilityStateController`).

모든 전이는 `AccessibilityStateController › refresh(reason:showAlert:requestSystemPrompt:)` 한 곳을 지난다.
메인 스레드가 아니면 스스로 메인으로 hop 한다.

| 트리거 | reason | showAlert | 시스템 프롬프트 |
| --- | --- | --- | --- |
| 앱 시작 | `launch` | X | O (테스트 제외, 1회만) |
| 앱 활성화 (`didBecomeActive`) | `app active` | X | X |
| 메뉴바 메뉴 열림 (`menuWillOpen`) | `menu` | X | X |
| Settings 열기 | `settings` | X | X |
| 사이트 실행 | `launch` | url/app 타입일 때만 O | X |
| AX 리사이즈 실패 알림 | `resize failure` | O | X |
| 권한 감지 폴링 (2s 간격, 최대 30s) | 직전 reason | X | X |

전이 결과:

- **granted**: 폴링 중단, alert 플래그 리셋
- **denied**: (프롬프트 요청 시) 프롬프트 + 30초 폴링 시작, 상태바 아이콘을 경고 삼각형 단 물범(`warningSealStatusBarImage`)으로 교체
- **granted → denied (revoke)**: error 로그 + alert 1회 (`didShowAlert`로 중복 차단)

> 리사이즈 실패는 권한 알림을 **오발**하지 않는다. `AccessibilityStateController › refresh`가 `AXIsProcessTrusted()`를 다시 확인하고 trusted면 즉시 return 하기 때문.
> 글로벌 단축키는 접근성 상태 머신과 독립이다. 권한이 없어도 단축키와 Finder 실행은 동작하고,
> URL/App은 실행되지만 AX 리사이즈만 생략한다.

---

## 4. 글로벌 단축키 흐름

`AppDelegate › configureGlobalHotKeys()`는 시작 시와 effective 등록 목록이 바뀔 때만
`GlobalHotKeyManager › configure(sites:optionShortcutsEnabled:actionHandler:)`를 호출한다.
같은 목록이면 manager가 no-op하고, 입력 소스 변경만 현재 키코드로 다시 등록한다.
`buildMenu()`는 NSMenu만 만들며 핫키·노치 창을 건드리지 않는다. `menuWillOpen` 뒤 들어온 rebuild 요청은
`MenuRebuildGate`가 모아 `menuDidClose` 다음 main tick에 한 번만 실행한다(I23).

```
globalHotKeyRegistrations()
├─ optionShortcutsEnabled == false → 빈 등록 목록
├─ "." → openMenu
├─ "," → openSettings
├─ sanitized site.shortcut → launchSite(original index)
├─ Quick Note 키(기본 N) → openQuickNote
├─ Cover Screens 키(기본 L) → coverScreens
└─ Center Window 키(기본 /) → centerWindow (사이트·Quick Note·Cover Screens와 겹치면 미등록)

configure()
├─ 이전 EventHotKeyRef 전부 UnregisterEventHotKey
├─ 현재 ASCII-capable keyboard layout에서 문자→keyCode 계산
├─ Option + keyCode만 RegisterEventHotKey
└─ kEventHotKeyPressed 수신 → action ID 조회 → main async
```

- macOS는 등록된 Option 조합만 Chap에 전달한다. 일반 keyDown은 Chap 프로세스를 통과하지 않는다.
- Settings > General의 `Option-Key Triggers`를 끄면 `⌥.`, `⌥,`, 사이트 단축키 등록과
  메뉴의 Option key equivalent가 모두 즉시 해제된다. 사이트별 shortcut 설정값 자체는 유지된다.
- `.`/`,`를 사이트 단축키로 쓸 수는 없다 (I7 + `validateConfig`가 차단).
- Tools의 Quick Note·Cover Screens에 배정된 키는 런처 입력에서 즉시 거부되고, 이미 들어온 값은 `validateConfig`가 저장·import에서 차단한다.
  Center Window 키는 런처 입력에서만 거부한다. 예전부터 같은 키를 쓰던 런처는 그대로 유효하고, 그때는 Center Window가 등록되지 않는다.
- 문자→keyCode는 `TISCopyCurrentASCIICapableKeyboardLayoutInputSource` + `UCKeyTranslate`를 쓴다.
  한글/일본어 IME 활성 상태에서도 ASCII 레이아웃을 얻고 AZERTY/Dvorak 물리 배열도 반영한다.
- `kTISNotifySelectedKeyboardInputSourceChanged`를 받아도 ASCII keyboard layout ID가 실제로
  달라졌을 때만 현재 layout으로 전체 단축키를 재등록한다.
- 다른 앱이 같은 조합을 먼저 등록했으면 해당 `RegisterEventHotKey`만 실패하고 status를 error 로그에 남긴다.
- 테스트 프로세스에서는 시스템 전역 단축키를 등록하지 않는다.
- 메뉴 열림 중 `isStatusMenuOpen`으로 중복 popUp을 막는다.
- 메뉴 항목에도 같은 키가 `keyEquivalent + .option`으로 붙어 있어, 앱이 활성 상태일 때는 메뉴 경로로도 실행된다.

---

## 5. 사이트 실행 공통 흐름

`AppDelegate › launchSite(_:)` — 항상 메인 스레드.

```
launchSite(site)
├─ accessibilityController.refresh(reason:"launch", showAlert: type ∈ {url, app})
├─ config.showGuideWindow && type == .url && targetScreen != nil
│     → GuideWindow.show(centeredBounds) → guideToken 보관
└─ switch site.launchType
   ├─ .url    → ChromeLauncher.launch(site) { GuideWindow.dismiss(guideToken) }
   ├─ .app    → AppLauncher.launch(site)             (guide 없음)
   └─ .finder → folderPath 검증 → 존재 확인 → 화면 결정 → FinderLauncher.openAndResize
                (화면이 없으면 NSWorkspace.open 만, 리사이즈 없음)
```

가이드 창은 **url 타입에만** 뜬다. Finder 타입의 경로 검증은 여기(AppDelegate)에서 하고,
app 타입의 필수값 검증은 각 런처 진입부에서 한다.

---

## 6. 크기·위치 결정 파이프라인

모든 런처가 공유한다. 전부 `ChapCore/WindowGeometry.swift`(크기·좌표)와 `DisplayMatching.swift`(디스플레이 매칭)의 순수 함수 + NSScreen 래퍼.

### 6.1 대상 화면 — `targetScreen(for:)`

```
resolvedDisplayIndex(displayIdentifier, displayName, among: 연결된 화면들)
  1. displayIdentifier(CGDisplay UUID) 완전 일치        ← 최우선
  2. displayName 이 정확히 1개 화면과 일치              ← 같은 이름 2개면 포기 (임의 선택 금지)
  3. nil → cursorScreen (커서 화면 → NSScreen.main → screens.first)
```

### 6.2 크기 — `effectiveWindowSize(for:on:)`

```
1. site가 명시적 display target을 가리키나?
   → 그렇다면 화면별 override를 무시하고 site.windowSizePreset 또는 site.width × site.height를 대상 화면에 맞춰 반환
2. Follow Cursor이고 이 화면에 해당하는 displaySizeOverrides 항목이 있나? (UUID → unique name 순 매칭)
   → 있으면 그 override의 preset(있으면) 또는 custom w/h를 화면에 맞춰 반환   [종료]
3. site.windowSizePreset 이 알려진 preset 인가?
   → 기준 화면 = Follow Cursor면 builtInScreen, 명시적 target이면 대상 화면
   → 기준 화면 비율로 크기 산출 후 실행 화면에 맞춤(fit)                        [종료]
4. site.width × site.height 를 실행 화면에 맞춤(fit)
```

`fittedSize`는 요청/최대 모두 최소 100pt로 클램프하고 종횡비를 유지하며 축소한다.
확대는 하지 않는다 (`scale = min(1.0, ...)`).

### 6.3 위치 — `centeredBounds(for:on:)`

`visibleFrame`(메뉴바·Dock 제외) 중앙에 배치하고, **좌상단 원점 bounds**를 반환한다.

```
좌표계 주의
  NSScreen  : 좌하단 원점 (AppKit)
  AX / AppleScript : 좌상단 원점
  변환 기준 : primaryHeight = NSScreen.screens.first.frame.height (글로벌 원점)
```

각 런처는 이 bounds를 `position = (left, top)`, `size = (right-left, bottom-top)`로 바꿔 AX에 넘긴다.
`GuideWindow`만 반대 방향 변환(`appKitFrame(fromTopLeft:)`)을 써서 NSWindow로 그린다.

---

## 7. 런처별 상세 흐름

### 7.1 URL — `ChromeLauncher`

전제: `/Applications/Google Chrome.app` 존재 + `launchURLHost`가 http(s) URL로 인정.

**모든 단계가 단일 serial queue `requestCoordinator`에서 실행된다** (I4).

```
[main]  경로/URL/화면 검증 → bounds 계산 → enqueue
[coordinator]
 1. queueWait 로깅 (대기 시간과 처리 시간을 분리 기록)
 2. reuseExistingWindow == true이면 사이트별 세션 window ID를 확인
      현재 Chrome 프로세스 세션과 ID가 모두 일치 → 해당 window 전면화·bounds 적용 → 종료
      ID 없음/무효/Chrome 재시작 → 아래 새 창 흐름으로 폴백 (사용자 탭 URL 검색 금지)
 3. baseline: Chrome PID 확보 → captureExistingWindows(최대 5회 × 30ms)
 4. Process: /usr/bin/open -na "Google Chrome" --args --app=<url>
 5. 권한 없으면 여기서 종료 (리사이즈 없이 실행만)
 6. 폴링: 새 창(baseline 차집합) 탐색
      running : 50ms × 120회  = 최대 6초
      cold    : 100ms × 100회 = 최대 10초
 7. ClaimedWindowRegistry.claimFirstUnclaimed(새 창 후보, liveWindows)
      → 이미 다른 launch가 가져간 창은 건너뛰고, 닫힌 창은 레지스트리에서 정리
 8. axApplyBounds → level 판정 (§8)
 9. reuseExistingWindow == true이고 AX 대상 새 창을 식별했으면 launch 전후 Chrome window ID 차집합 확인
      정확히 1개 → 해당 site의 현재 Chap/Chrome 세션 소유 창으로 기억
      0개/2개 이상/자동화 실패 → 기억하지 않음 (다음 실행도 새 창)
10. 단계별 timing 로그 + ResizeLogger.log(type:"url") + onComplete → 가이드 창 닫기
```

- 매 폴링에서 live Chrome 프로세스를 다시 조회해 가장 최근 프로세스를 관찰한다. PID가 바뀌면
  실행 전 window fingerprint를 새 PID의 창에서 차감해 복원 창과 요청 창을 구분한다.
- 새 창을 못 찾으면 `result == nil` → `detail = "no new window found"`.
- 재사용은 URL 검색이 아니라 해당 launchable이 직접 만든 Chrome window ID 소유권으로 판정한다.
  토글 활성화 후 첫 실행은 항상 새 --app 창을 열고, launch 전후 ID 차집합이 정확히 1개일 때만
  **현재 Chap 실행 세션과 Chrome 프로세스 세션 동안** 기억한다. 로그인 리다이렉트로 URL이 바뀌어도
  같은 ID를 재사용하며, 토글 비활성화·URL 변경·창 종료·Chrome 재시작 시 ID를 폐기한다.
  기존 사용자 탭은 URL이 같아도 검색하거나 재사용하지 않는다.
  최초 사용 시 macOS가 Chrome 자동화 권한을 요청할 수 있다. 거부되면 한 번 권한 안내를 표시하고
  새 창 흐름으로 폴백한다.
- 단계별 timing은 baseline·launch request·window wait·AX apply를 분리하고, 관찰된 PID 경로와
  최초 PID event·원래 baseline PID 복귀 시점을 함께 기록한다. PID 선택 정책과 폴링 동작은 바꾸지 않는다.

#### 7.1.1 Chrome `--app` 창 재사용 계약

목적은 "같은 URL을 찾아 재사용"하는 것이 아니라, **특정 launchable의 명령으로 Chap이 만든 창을
다음 명령에서도 다시 사용**하는 것이다. 설정 토글을 켠 시점에는 Chrome 상태를 캡처하지 않는다.
사용자가 몇 분 뒤 처음 명령을 실행해도 그 명령의 실행 직전/직후 상태만 비교한다.

세션 상태는 `ChromeLauncher.trackedWindows` 메모리에만 아래 형태로 보관한다.

| 필드 | 용도 |
| --- | --- |
| dictionary key `Site.id` | 설정 목록의 각 launchable을 서로 독립적으로 구분 |
| `url` | 연결 후 launchable URL이 변경됐는지 판정(공백 제거 후 비교) |
| `windowID` | Chrome AppleScript `window.id`; 전면화·리사이즈할 유일한 대상 |
| `processPID` | 다른 Chrome 프로세스 세션에서 ID가 우연히 재사용되는 것을 차단 |
| `processLaunchDate` | 같은 PID 값이 재할당된 경우까지 차단 |

이 상태는 `~/.chap.json`이나 `UserDefaults`에 영속화하지 않는다. 따라서 Chap 재시작 후에는 이전
창을 인계받지 않고, 각 launchable의 다음 실행을 최초 연결 실행으로 취급한다.

**최초 연결 실행 (`rememberCreatedChromeWindow`)**

```
1. requestCoordinator에서 실행 직전 Chrome window ID 전체를 AppleScript로 캡처
   - Chrome 실행 중: 현재 ID 집합
   - Chrome 미실행: 빈 집합
2. open -na "Google Chrome" --args --app=<configured-url>
3. AX baseline 차집합으로 이 요청이 만든 새 창 하나를 식별하고 bounds 적용 시도
4. Chrome window ID를 최대 5회, 50ms 간격으로 다시 캡처
5. afterIDs - beforeIDs가 정확히 1개일 때만 그 ID와 Chrome 프로세스 세션을 Site.id에 저장
```

- 차집합이 0개면 생성 ID가 아직 보이지 않거나 창 생성에 실패한 것이므로 저장하지 않는다.
- 차집합이 2개 이상이면 어느 창이 이 명령의 소유인지 증명할 수 없으므로 저장하지 않는다.
- 실행 전/후 ID 캡처가 자동화 권한이나 스크립트 오류로 실패해도 추측하지 않는다.
- AX 대상 새 창을 식별하지 못하거나 접근성 권한이 없어 AX 단계 전에 종료하면 저장하지 않는다.
- 저장하지 못한 경우 다음 명령도 새 `--app` 창을 열고 동일한 연결 절차를 다시 시도한다.

**연결된 창 재사용 (`reuseExistingWindow`)**

```
1. trackedWindows[Site.id] 존재 + 저장 URL == 현재 설정 URL 확인
2. 현재 Chrome PID + process launch date가 저장 세션과 모두 일치하는지 확인
3. AppleScript: first window whose id is <windowID>
4. 그 창의 index를 1로 설정하고 Chrome 활성화
5. 같은 windowID에 bounds를 직접 설정
6. 성공하면 새 open 명령 없이 종료
```

실제 탭 URL은 판정에 사용하지 않는다. 따라서 로그인·리다이렉트·SPA 이동으로 열린 페이지의 URL이
바뀌어도 같은 창 ID를 재사용한다. 반대로 일반 Chrome 탭의 URL이 설정 URL과 같아도 그 탭이나
부모 창을 검색하지 않는다. `focused window`, `frontmost window`, 제목 검색도 폴백으로 사용하지
않는다. 이 금지 규칙은 I14이며, 지키지 않으면 사용자가 작업 중인 Chrome 창이 이동한다.

**연결 폐기와 폴백**

| 조건 | 처리 |
| --- | --- |
| Reuse 토글 끔 / launchable 삭제 / URL 타입 아님 | `configureWindowReuse`가 해당 `Site.id` 상태 제거 |
| 설정 URL 변경 | 저장 URL 불일치로 상태 제거 |
| Chrome 종료·재시작 | PID 또는 launch date 불일치로 상태 제거 |
| 연결 창 닫힘 | ID 조회의 `not-found` 응답으로 상태 제거 |
| 저장 ID 없음 또는 위 검증 실패 | 새 `--app` 창 생성 흐름으로 폴백 |
| 자동화 응답 오류·권한 거부 | 기존 상태를 추측해 변경하지 않고 새 창 흐름으로 폴백. 일시 오류는 150ms 후 1회 재시도(ChromeReuseRetryPolicy) 후 폴백하고, 권한 거부는 즉시 폴백 |

`configureWindowReuse`와 launch 요청은 모두 `requestCoordinator`에 enqueue되므로 상태 필터링과
읽기·쓰기 사이에 데이터 경합이 없다. 여러 URL 명령도 같은 serial queue를 통과해 각 실행의
before/after ID 스냅샷이 서로 섞이지 않는다.

Chrome 자동화는 window ID 열거·조회·bounds 설정에 필요하고, 접근성 권한은 새 창 AX 식별과
검증에 필요하다. 자동화 권한 오류 `-1743`은 안내를 한 번만 표시한다. 어느 권한이 없더라도
URL 실행 자체는 막지 않으며, 소유권을 증명할 수 없는 기존 창을 대신 선택하지 않고 새 창을 연다.

### 7.2 App — `AppLauncher`

전제: `appPath` 존재. 권한 없거나 화면 없으면 `openApplication`만 하고 종료.

**관찰 정책** (`resizeObservationPolicy`):

| 앱 | 상태 | timeout | postResizeGrace | focusedFallbackDelay |
| --- | --- | --- | --- | --- |
| 일반 | running | 8s | 3s | 0.2s |
| 일반 | cold | 20s | 3s | 20s (= timeout) |
| Office | running | 30s | 20s | 0.2s |
| Office | cold | 30s | 20s | 30s (= timeout) |

Office 판정은 prefix가 아니라 **명시 allowlist**다: `com.microsoft.Powerpoint` / `Excel` / `Word` / `onenote.mac`.
(Teams·Outlook 같은 비문서형 앱이 걸리지 않게 하기 위함. PowerPoint의 ID 표기는 `Powerpoint`가 맞다.)

```
[serial userInitiated preparation] baseline 캡처 (5×30ms 재시도 포함)
   → [main sync] openApplication(activates: true) 제출
[NSWorkspace 콜백]
   policy 결정 → observationRegistry.begin(key: bundleId) → token 발급
[global(userInitiated)]              ← 관찰이 30초까지 갈 수 있어 전용 백그라운드에서 실행
   observeAndResizeOneWindow()
   ├─ AXObserverCreate 실패 → axResizePolling() 폴백 (120ms 간격, Office 교체/grace 포함 같은 정책)
   ├─ kAXWindowCreatedNotification 구독 + run loop source 등록
   └─ while now < deadline && 관찰이 최신(token)
        · 1초마다 창 스냅샷 debug 로깅
        · baseline에 없는 창들에 resizeIfNewStandardWindow()
        · CFRunLoopRunInMode(0.05)          ← 50ms 재스캔 + 콜백 처리
        · elapsed >= focusedFallbackDelay && 아직 리사이즈 못했고 시도 안 했으면
              focusedWindowFallback() 1회
              일반 앱은 성공 시 종료, Office는 성공해도 문서창을 계속 관찰
        · 일반 앱  : 새 창 리사이즈 성공 후 grace(3s) 지나면 break
        · Office  : 리사이즈 성공 후 grace(20s) 동안 새 문서창 계속 대기 → 지나면 break
   → 루프 종료 후 아직 리사이즈 못했으면 focusedWindowFallback() 한 번 더
```

**대상 창 자격** (`isEligibleWindowMetadata`, 순수 함수 · 테스트 있음):

```
role == AXWindow && canSetPosition && canSetSize   ← 필수
  └ subrole == AXStandardWindow            → 자격 있음
  └ 그 외 subrole                          → Office 앱일 때만 자격 있음
```

AXHelpTag 등 보조 요소가 걸러지고, Office의 리사이즈 가능한 비표준 문서창은 통과한다.

**교체 정책**: 일반 앱은 첫 성공 창 하나로 끝. Office는 focused fallback이나 시작창을 먼저
리사이즈했어도 grace 동안 새 문서창을 기다려 **이전 리사이즈를 교체**한다. 처리 완료한 창은
다시 적용하지 않는다. AXObserver 생성 실패 시 polling 폴백도 같은 규칙을 따른다.

**supersede**: 같은 앱을 다시 실행하면 새 token이 발급되고, 이전 관찰은 다음 루프 검사에서 빠져나와
`wasSuperseded: true`로 조용히 끝난다. 로그·CSV를 남기지 않는다.

### 7.3 Finder — `FinderLauncher`

단일 AppleScript로 열기와 bounds 설정을 **한 번에** 한다 → 딜레이·폴링이 없다.

```
osascript -e '
  tell application "Finder"
    set targetFolder to (POSIX file "<escaped>") as alias
    open targetFolder
    set bounds of front window to {l, t, r, b}
    activate
  end tell'
```

- 경로는 `\` → `\\`, `"` → `\"` 로 이스케이프한다.
- `global()` 큐에서 실행하고, **`waitUntilExit` 전에 stderr를 먼저 읽는다** (파이프 버퍼 데드락 방지).
- 실패해도 alert를 띄우지 않고 error 로그만 남긴다. `ResizeLogger`에도 기록하지 않는다.
- 필요 권한은 Accessibility가 아니라 **Automation**(Apple Events)이다.

---

## 8. AX bounds 적용과 검증

`LauncherUtils › axApplyBounds` — 모든 런처의 공통 종점.

`axApplyBounds(_:position:size:)`의 순서는 다음과 같다.

```
AX minimum size 확인 → Enhanced UI 필요 시 잠시 끄기
→ set size → set position → set size → 20ms → readback
→ 실제 size가 4pt 넘게 다르면 실제 size 기준 중앙 position 재적용 → 20ms → readback
→ Enhanced UI 원상복구
```

`size → position → size`는 현재 화면에서 첫 size가 clamp되더라도 대상 화면으로 옮긴 뒤 다시 적용하기 위한 순서다.

**판정** — `AXBoundsResult.determineLevel` (순수 함수, tolerance 4px):

| position | size | level |
| --- | --- | --- |
| 범위 내 | 범위 내 | `fully` |
| 하나만 범위 내 | | `partial` |
| 둘 다 벗어남 / 둘 다 읽기 실패 | | `failed` |

readback을 못 하면 그 축은 실패로 본다. **AX set이 `.success`를 반환해도 readback이 없으면 성공이 아니다** (I2).

**진단 문자열** — `AXBoundsResult.diagnosticSummary` (콤마 없음 = CSV 한 칸에 들어간다):

```
posReq=(197 140) posAct=(197 140) pos=ok
sizeReq=1118x680 sizeAct=1118x680 size=ok
posErr=0 sizeErr=0
```

- `pos`/`size` 값은 `ok` / `off` / `unreadable` 세 가지. `off`(값이 다름)와 `unreadable`(읽기 실패)을 구분하는 것이 목적이다.
- 대상 창을 아예 못 찾은 경우엔 대신 창 상태 요약이 들어간다: `windows=1 focused=[role=... canSetSize=true]`.

---

## 9. 설정 흐름

Settings는 macOS 표준 설정 툴바(`SettingsToolbarController`, `.preference`)의 `Launchers`·`General`·`Notch`·`Tools`로 본문을 전환한다. 툴바와 SwiftUI 본문은 `SettingsNavigation.tab`을 함께 보고, 창 제목은 고른 탭 이름이다.
AppKit이 최초 720×720 크기(가장 긴 Notch 탭 ≈655pt, 카메라 권한 줄이 붙어도 스크롤 없이 들어간다), 720×560 최소 크기와 사용자의 가로·세로 리사이즈를 소유하고, SettingsHostingController는 SwiftUI fitting size가 창 높이를 되돌리지 않게 한다.
Launchers에서만 왼쪽 sidebar를 만들고, 나머지 탭은 Form의 스크롤 영역을 창 전체 폭으로 두어 스크롤바를 맨 오른쪽에 붙인다. 실제 설정 내용은 560pt 폭으로 가운데 정렬한다. 세로는 위 정렬이다(탭을 바꿔도 첫 섹션 위치가 같고 행이 생기거나 사라져도 내용이 움직이지 않는다). 각 탭은 switch로 하나만
생성해 숨은 탭의 observer·onChange가 계속 살아 있지 않게 한다. Launchers는 실행 항목·창 설정을, General은 Option 단축키·Guide Window·로그인 실행·
Wag With CPU와 메뉴 섹션 표시 여부를, Notch는 런처 on/off·6칸 위젯·Screenshots 폴더·Custom/Glass를,
Tools는 Quick Note와 Cover Screens를 관리한다. Launchers 상세도 같은 grouped Form 두 섹션을 쓴다. 첫 섹션 제목이 항목 종류(URL · App · Finder)를 알리고, 종류는 사이드바 섹션의 +로 만들 때 정해져 편집 화면에서 바꾸지 않는다. 행에는 제목과 컨트롤만 두고 설명은 툴팁으로 보낸다. Name+대상 필드와 Display+Follow Cursor는 각각 한 행으로 묶는다. Size 프리셋과 그 아래 Preview만 공간형 전체 폭 행을 사용하며, 모니터가 하나면 Preview는 배치도 없이 낮게 그린다.

### 9.1 로드 — `ConfigStore.load(connectedDisplays:)`

```
파일 읽기 실패        → ConfigStoreError.readFailed → Config.default (alert 없음)
JSON decode 실패      → decodeFailed → alert("Config file is corrupted") + Config.default
성공
 ├─ Shell 제거 마이그레이션 (2.1)
 │    · decode가 `SiteEntry`로 `launchType == "shell"` 사이트를 걸러 `removedShellSiteNames`에 기록
 │    · `"scripts"` 노치 칸 → `.screenshots`(이미 있으면 `.none`), `didMigrateScriptsWidget` 표시
 │    · 흔적이 있으면 원본을 `~/.chap.json.shell-scripts.bak`에 **한 번만** 백업(기존 보관본은 유지),
 │      백업 성공 시에만 파일을 다시 써서 Shell 흔적 제거. 백업 실패 시 파일을 그대로 둔다
 ├─ optionShortcutsEnabled 누락 시 true (기존 config 동작 유지)
 ├─ sanitizedShortcuts   빈값/다글자/예약키/중복(대소문자 무시, 앞의 것 유지) → nil
 ├─ migrateDisplayIdentifiers
 │    · UUID가 연결돼 있으면 유지하고 displayName만 최신화
 │    · UUID 없거나 stale이면 이름으로 폴백. 이름이 정확히 1개 화면과 일치할 때만 UUID 보강
 │    · 0개 → disconnectedDisplay 경고 / 2개 이상 → ambiguousDisplay 경고 (자동 선택 안 함)
 └─ 값이 바뀌었으면 즉시 save() (shortcut/display 정규화 또는 백업 성공한 Shell 제거 = .bak 생성 후 atomic write)
```

`AppDelegate › loadConfig()`는 `removedShellSiteNames`가 비어 있지 않으면 `ShellRemovalNotice`
문구로 제거 목록을 알리는 1회성 alert를 띄우고, 백업이 있으면 'Show Backup in Finder'를 제공한다.
파일이 다시 쓰였으므로 다음 실행부터는 뜨지 않는다(백업 실패로 파일을 못 바꾼 경우만 반복).

레거시 호환은 decode 시점에 흡수된다: `hotkey`→`shortcut`, `showGhostWindow`→`showGuideWindow`,
`x`/`y`는 decode만 하고 버림, `runInBackground`는 키 자체가 없음.

### 9.2 저장

두 단계 검증이다. **UI와 AppDelegate가 각각 `validateConfig` 전체를 돌린다** (선택된 항목만이 아니라 전체 sites).

```
SettingsView.save(showAlerts:)
 ├─ validateConfig(전체)
 │    자동 저장(showAlerts=false)이고 invalid → 조용히 중단      ← 편집 중 사이트가 있어도 방해하지 않음
 │    수동 저장이고 invalid → 에러 목록 alert 후 중단
 │    warning 있으면 저장 먼저 하고 안내 alert
 └─ vm.onSave(payload)  → AppDelegate 클로저
      ├─ validateConfig 재검증 → invalid면 alert + false 반환
      ├─ configStore.save (기존 파일을 .bak로 복사 후 atomic write)
      ├─ self.config 갱신 → Chrome reuse / Login Item / Status icon 적용
      ├─ menu·effective hotkey·notch snapshot을 독립 비교해 바뀐 대상만 갱신
      └─ true 반환 → vm.markSaved() (hasChanges = false)
```

`onSave`가 `false`를 반환하면 `markSaved()`가 호출되지 않으므로, 저장 실패 시 변경 상태가 유지된다.
전역 설정은 `saveGlobals()`가 `vm.globalsConfig`를 통해 현재 global 값과 마지막 저장
`originalSites`만 보낸다. Tools의 Cover Screens 문구 debounce는 탭을 떠나거나 창을 닫기 전에 flush해
다른 global 설정과 같은 저장 계약을 지킨다. 따라서 편집 중인 invalid Launcher 초안은 General·Notch·Tools 저장을 막거나
함께 저장되지 않는다. `hasChanges`는 창 닫기/종료 시 확인 alert의 근거다.
`Site.==`는 `id`(세션 한정 UUID)를 제외한 값 비교다.

### 9.3 Import — `normalizeForImport`

Import entry는 `vm.hasChanges`면 먼저 교체 확인을 받는다. 확인 뒤에는 Export와 같은 전체 Config를 복원하되,
사이트·화면 값은 아래 정규화와 validation을 먼저 통과한다. `notchCollapsedWidgets`는 AppDelegate가 현재 Mac 값을 유지한다.

```
decode → 안전 정규화 → 전체 validateConfig → blocking 이슈 있으면 파일·VM 무변경으로 중단
```

정규화(각각 fixes로 사용자에게 보고):
- width/height < 100 → 100으로 올림 (override 포함)
- 알 수 없는 preset ID → nil (Custom)
- display UUID/이름 마이그레이션
- 잘못된/중복 shortcut 제거

성공 시 일반 저장과 같은 `vm.onSave(payload)` 경로를 사용한다. 따라서 AppDelegate가 재검증 후
`configStore.save` → config 갱신 → Login Item 즉시 적용 → 메뉴 재구성을 수행하고, 성공한 경우에만
VM 갱신 → `markSaved()` → fixes/warnings 요약 alert로 이어진다.

### 9.4 Export

디스크 파일이 아니라 **현재 편집 상태**(저장 안 된 변경 포함)를 pretty-printed JSON으로 내보낸다.
hidden menu와 노치 설정도 모두 포함한다. 기본 위치 `~/Downloads`.

### 9.5 Notch 런처·Chap Drop

```
Settings → Notch Launcher on
  └ NotchLauncherController.update
      ├ dockScreen(): 노치 화면 → 없으면 메뉴 막대가 있는 주 화면
      ├ 노치 있음: 투명 hotzone 창을 하드웨어 노치에 배치 + Drop 파일이 있으면 우측 count 배지
      └ 노치 없음: 창을 띄우지 않고 150ms 마우스 위치 폴링(hoverZone = 화면 위쪽 가운데 200pt ×
        메뉴 막대 높이). 구역에 "들어오는 순간"에만 열고, 닫은 뒤에는 한 번 벗어나야 다시 열린다.
        배지도 두지 않는다 (메뉴 막대를 가리지 않기 위해)

노치 hover
  → showPanel(forDrop:false)
  → LauncherListPolicy 기반 위젯 6칸(빈 칸·접힌 선반 제외 한 줄) + 조건부 Drop 파일 행
     1·2번 칸은 Screenshots·Downloads 선반 고정, 접힌 선반은 검정 띠 왼쪽 아이콘(notchCollapsedWidgets)
  → 런처 칸 제목 뒤 › 클릭: hidePanel → showSettings(focusing: type) → 다음 틱에 SettingsView.focusLaunchType 알림
    → Launchers 탭 + 그 타입 첫 항목 선택
    Launchers(Sites|Finder) 칸만 제목 줄이 탭: 다른 탭 아이콘 클릭은 탭 전환
    (UserDefaults ChapLauncherTab). 제목 줄 빈 자리 클릭은 옆 탭,
    칸 위 두 손가락 가로 스와이프는 NSEvent 로컬 모니터(.scrollWheel, 칸 hover 중에만) → TabSwipeTracker → 한 칸, 고른 탭 이름은 누를 수 없고 뒤의 ›만 그 설정 열기.
    Apps 칸은 탭 없이 제목 "Apps" 하나와 아이콘 격자이며, ›는 Launchers의 App 항목을 연다. 등록한 앱이 없으면 칸을 보이지 않는다
  → 칸 클릭 실행: LauncherListPolicy.resizesOnNotchLaunch가 false(단축키 없는 앱)면 AppLauncher.open(크기 조정 없음),
    아니면 launchSite(site)로 메뉴·단축키와 같은 경로
  → Quick Note 아이콘 또는 ⌥N(GlobalHotKeyAction.openQuickNote): requestClose로 도커 닫기 → QuickNoteWindow.show()
    ⌥ 키는 QuickNoteShortcutPolicy.registeredKey: 사이트/예약키와 안 겹칠 때 등록 (노치 상태와 무관, Tools 탭에서 설정)
    새 창이면 autosave 크기 복원 → QuickNotePlacement.origin으로 노치 바로 아래 가운데 배치. 열려 있으면 같은 자리로
    되돌리고(setFrame animate, 0.18초) 앞으로.
    페이지: UserDefaults ChapQuickNotePage(1–7)의 페이지를 연다. 색 점·⌘1–⌘7(handleKeyDown → selectPageRequest)로 바꾸면
    지금 페이지를 flush → 세대 증가·상태 비움 → 새 페이지 로드(늦게 온 옛 로드 결과는 페이지가 다르면 버림).
    메모 로드: saveQueue에서 QuickNoteStore(page:).loadResult — text / preserved(원본을 Backups로 옮김, 빈 메모로 시작) /
    locked(편집 금지, 원본 보존). 저장: saveQueue에서 이전 내용 백업(QuickNoteBackupPolicy) → atomic write.
    창 닫기(Esc 또는 닫기 버튼) 시 willClose → flushRequest, 종료 시 flushRequest + drainPendingSaves로
    마지막 입력을 파일에 쓴다. Esc는 QuickNoteWindow.handleKeyDown(local key monitor)이 TextEditor보다 먼저 받아 삼킨다
  → Mirror 아이콘(상단 띠): 누르면 MirrorCamera.attachAndStart가 카메라 큐에서 미리보기를 연결하고,
    좌우 반전을 준비한 뒤 token이 아직 유효할 때만 같은 큐에서 캡처를 시작한다. 끄기·닫힘은 token을 즉시
    무효화하고 stop하므로 느린 초기 연결 뒤 카메라가 다시 켜지지 않는다
  → Keep Awake 칸(다이얼): 호를 끌어 1~12시간 → UserDefaults ChapFocusPresetDuration에 기억.
    안쪽 원 클릭 → NotchFocusView.activateRequest(duration) → AppDelegate가
    KeepAwakePolicy.focusPreset(forRequestedDuration:)으로 검증(프리셋 또는 1~12 정수 시간만) → keepAwake.activate.
    켜진 동안 다시 클릭 → deactivateRequest → keepAwake.deactivate (메뉴 Keep Awake와 같은 세션)
  → To-do 칸: 변경마다 TodoStore 순수 함수로 새 배열 → @State 갱신 → utility 직렬 큐에서 Todos.json atomic write.
    체크 시 NotchTodoView.didCompleteNotification → 띠의 물범이 꼬리를 한 번 까딱
  → To-do 입력: 패널이 key가 되어 입력. 커서가 텍스트에 있으면 visibility 판정이 닫지 않음.
    Esc(keyDown 로컬 모니터) 또는 key 상실 후 일반 규칙. 닫히기 직전 willHidePanel → 카메라 stop
  → 80ms common-mode mouse polling
  → 노치·패널·배지 영역 밖 200ms → 180ms 접힘 후 orderOut

파일 drag enter (노치/Drop 배지)
  → showPanel(forDrop:true)       빈 위젯이어도 패널 생성
  → revealModel.isDropTargetActive = true
  → 메인 도커 위 반투명 "Drop here" overlay
  → ChapDrop.storeAsync           utility serial queue에서 원본 북마크 참조 저장
                                   (임시 위치 항목만 Drop 폴더에 collision-safe copy)
  → main에서 didChangeNotification → Drop 행·count 배지 비동기 갱신
```

- 위젯 설정은 drag/drop 외에도 context menu·VoiceOver actions로 동일하게 조작한다.
- URL·Finder는 최대 4개, App은 최대 6개. 노치 한 칸은 해당 타입의 전부를 표시한다(Apps는 4개까지 2열·5~6개 3열 아이콘, 필요한 줄만).
- To-do 칸 폭은 도커를 열 때 저장된 항목으로 정하고(140–240pt) 열려 있는 동안 고정한다. 바뀐 항목은 다음에 열 때 반영된다.
- Screenshots 위젯은 시스템 스크린샷 위치를, Downloads 위젯은 `~/Downloads`를 2초마다 background scan하며
  원본을 이동하지 않는다. 패널과 보이는 선반에서 같은 순간 요청한 스캔은 `ShelfScanCoordinator`가 소스별로
  한 번만 실행하고 같은 snapshot을 main queue에서 모든 요청자에게 돌려준다(I17). 스크린샷 위치는 읽기만 하며, 바꾸는 길은 Settings → Notch → Screenshots의 Change…가 여는
  macOS 스크린샷 앱(옵션 → 기타 위치…)뿐이다. Downloads는 받는 중·숨김·폴더를 빼고 받은 시각 순 최대 12개(`DownloadsShelfPolicy`).
- To-do는 `~/Library/Application Support/Chap/Todos.json`에만 저장하며 config Export/Import에 섞이지 않는다.
- Chap Drop은 원본을 북마크로 참조한다(`DropStore`, 목록은 `~/Library/Application Support/Chap/Drop/.references.json`).
  원본을 옮기면 따라가고, 연결된 볼륨에서 지우면 다음 읽기 때 목록에서 빠진다. 외장 볼륨 UUID가 mount 목록에 없으면
  항목은 잠시 숨기되 참조를 지우지 않고, mount/unmount 알림 뒤 직렬 큐에서 재검사해 다시 연결되면 되살린다(I24).
  임시 위치(`/var/folders`, `/tmp`)에서 온 항목과 2.7 이전
  복사본만 Drop 폴더에 Chap 사본으로 둔다. **보관함에서 빼기는 참조만 지우고 원본 파일은 절대 삭제하지 않는다**(Chap 사본만 삭제).
- Custom은 색·불투명도 페이드, Glass는 macOS 26+의 public `glassEffect` API.
  재질은 늘 Regular이고 appearance(System/Light/Dark)만 고르며, System은
  macOS appearance를 따른다.
- 디스플레이 파라미터 변경 알림은 150ms debounce 후 hotzone/배지를 재배치하거나 tearDown한다.

---

### 9.6 Cover Screens (화면 가림막)

```
⌥L(GlobalHotKeyAction.coverScreens, CoverScreensPolicy.registeredShortcut: 예약키·사이트·Quick Note 키와 겹치면 미등록)
메뉴바 Cover Screens  또는  노치 띠 달 아이콘(NotchCoverScreensStripButton.request → AppDelegate, 이미 켜져 있으면 무시)
  └ toggleCoverScreens(): requestClose로 도커 접기 → CoverScreensController.turnOn()
      ├ IOPMAssertionCreateWithName(PreventUserIdleDisplaySleep, "Chap Cover Screens")
      │   → Keep Awake 어써션과 별개. 둘 중 하나가 풀려도 다른 쪽은 유지된다
      ├ NSScreen.screens마다 검정 창 1개 (.screenSaver, canJoinAllSpaces, 불투명)
      │   → clockScreenIndex(내장 화면, 없으면 첫 화면)의 창만 key, 그 화면에 낮잠 물범·시간·문구·안내
      │   → 나머지 화면은 CoverScreensCompanionView: 노치 띠와 같은 물범이 2~4초마다 꼬리를 까딱한다 (노치 띠는 7~12초).
      │     화면보호기처럼 떠다니며 가장자리에서 튕긴다 (companionDriftOrigin, 30fps; 동작 줄이기면 가운데 고정)
      ├ 켜기 직전 frontmostApplication 기억 (Chap 자신이면 nil)
      ├ OptionTap(optionHeldAtStart: 켤 때 ⌥가 눌려 있었는지) — ⌥L을 떼는 순간 걷히지 않게
      ├ 로컬 keyDown·flagsChanged 모니터:
      │   flagsChanged: ⌥ 눌림 → 뗌, 그 사이 다른 키·⌘⌃⇧ 없음이면 turnOff
      │   keyDown: OptionTap 무효화(⌥+키는 탭 아님) 후 삼키고, 자동 반복이 아닌 입력만 모아 3초 안 10연타면 turnOff
      ├ 전역 keyDown·flagsChanged 모니터: Chap이 포커스를 잃었을 때도 같은 판정 + 포커스 회수 (접근성 권한 필요)
      ├ didResignActive → 다음 틱에 NSApp.activate + 첫 창 makeKey (⌘Tab으로 뒤의 앱에 입력이 가지 않게)
      └ didChangeScreenParameters → 창 재배치 (새로 연결한 화면도 덮는다)

덮여 있는 동안: handleGlobalHotKeyAction은 아무것도 하지 않고, 노치 showPanel은
isSuppressedProvider로 막는다 (가림막 아래에 보이지 않는 창이 포커스를 가져가는 것을 막기 위해).

turnOff() → 모니터·관찰자 제거, 창 orderOut, 어써션 해제, 이전 앱 activate, 메뉴 문구 갱신
  └ didChangeNotification → 걷혔을 때만 showWelcomeBackAfterCoverScreens(): 중앙 HUD "Welcome back"
    (깨어 꼬리를 든 물범, CoverScreensReturnPolicy, anyScreen). 켜질 때는 띄우지 않는다
Chap 종료 → 프로세스와 함께 창·어써션 사라짐 (최후 수단)
```

- 클릭도 삼킨다(`CoverScreensWindow.mouseDown`). 가려진 앱이 눈먼 입력을 받지 않게 한다.
- 잠금이 아니다. 암호를 묻지 않고, 화면 공유·녹화는 덮인 검정을 그대로 담는다.
- 상태는 메모리에만 둔다. 다음 실행은 늘 꺼진 상태로 시작한다.

### 9.7 Center Window (맨 앞 창 가운데로)

```
⌥/(GlobalHotKeyAction.centerWindow, CenterWindowPolicy.registeredKey)  또는  메뉴바 Center Window
  └ centerFrontWindow(): accessibility refresh(showAlert) → 권한 없으면 끝
      └ WindowCenterer.centerFrontWindow(on: cursorScreen)   [main: frontmostApplication, visibleFrame]
          └ serial com.mingyupark.Chap.center-window:
              ├ AXFocusedWindow(없으면 AXMainWindow) — I26
              ├ AXStandardWindow(또는 Office) + position settable + !AXFullScreen + !AXMinimized
              ├ CenterWindowPolicy.centeredFrame: 크기 유지, visibleFrame보다 크면 줄임(크기 고정 창은 크기 그대로, 넘치는 축은 왼쪽·위에 붙임), 정수 pt
              ├ size settable: axApplyBounds(size → position → size, 읽어 확인, 클램프면 중앙 보정)
              │   아니면(계산기 등): axSetPosition만 하고 position 읽어 확인
              └ fullyApplied → main: 노치 빛 .snap (Also Glow When → Windows)
```

---

## 10. 스레드 · 큐 지도

| 작업 | 실행 컨텍스트 | 비고 |
| --- | --- | --- |
| Carbon hotkey 이벤트 | application event target | 등록된 Option 조합만 수신, 실제 동작은 main async |
| `launchSite`, 메뉴, alert, 창 | main | |
| Chrome 전체 파이프라인 | serial queue `ChromeRequestCoordinator` | Process 실행 포함 (I4) |
| App 실행 준비 baseline | serial `com.mingyupark.Chap.app-launch-preparation` | AX 재시도는 off-main, 각 baseline 뒤 main에서 NSWorkspace open 제출을 완료하고 다음 요청 처리(I25) |
| App 관찰 루프 | `global(qos: .userInitiated)` | 최대 30초 점유. AXObserver run loop source를 이 스레드 런루프에 붙인다 |
| Finder `Process` | `global()` | `waitUntilExit` 전에 파이프를 읽는다 |
| `ResizeLogger` 파일 쓰기 | 호출한 큐 그대로 | DEBUG 전용. `NSLock`으로 디렉터리/헤더/append 전체를 직렬화 |
| `GuideWindow` show/dismiss | 내부에서 main으로 hop | 토큰으로 소유권 판별 |
| Center Window AX (`WindowCenterer`) | serial `com.mingyupark.Chap.center-window` | 화면 값은 main에서 읽어 넘기고, 끝나면 노치 빛만 main으로 |
| Trackpad Edge Controls (`TrackpadEdgeController`) | 콜백 스레드(비공개) → serial `com.mingyupark.Chap.trackpad-edges` | 콜백은 값 복사만. 판정·CoreAudio·DisplayServices는 큐에서, HUD·진동·커서 고정은 main. 깨어나면 장치를 다시 연다(I27) |
| 노치 활동 (`NotchActivityController`, `PowerSourceWatcher`) | main | 전원 콜백은 메인 런루프, 새 파일 판정은 선반 스캔(utility) 뒤 main. 차례는 `NotchActivityQueue`, 끝나는 시각에 Timer 1개 |
| Cover Screens 창·키 모니터 (`CoverScreensController`) | main | 화면마다 창 1개, 로컬 keyDown 모니터 1개. 자체 IOKit 어써션을 들고 Keep Awake와 독립 |
| 카운트다운 타이머 (`ChapTimerController`) | main | 돌 때만 `DispatchSourceTimer` `wallDeadline` 1개. wake·메뉴 열기 때 재확인. 끝나면 소리·HUD 후 메뉴·노치 배지 갱신 |
| Keep Awake 만료 타이머 (`KeepAwakeController`) | main | 세션 활성 중에만 1개. `DispatchSourceTimer` `wallDeadline`이라 잠든 시간도 센다. wake 알림·메뉴 열기 때 벽시계로 재확인해 지난 세션을 즉시 정리하고, 잠든 사이 끝난 세션은 사운드·HUD 없이 끝낸다. 만료·해제 시 어써션 해제 후 메뉴 재구성 |
| Notch window·visibility timer | main + common run-loop mode | NSPanel/배지/hotzone 소유, 열린 동안 80ms polling |
| Chap Drop 참조 저장/빼기/list/count | serial utility queue | 완료·알림·UI 갱신만 main으로 복귀 |
| Screenshot/Downloads folder scan | 소스별 utility queue + main fan-out | 패널의 timer 하나가 2초마다 요청. `ShelfScanCoordinator`가 겹친 요청을 합치고 controlled 자식 뷰에 같은 snapshot 전달 |
| To-do 저장 (`NotchTodoView.saveQueue`) | serial utility queue | 칸이 처음 보일 때 같은 큐에서 1회 읽고, 변경마다 atomic write |
| Keep Awake 다이얼 → Keep Awake | main (NotificationCenter, queue: .main) | 요청 길이를 `focusPreset(forRequestedDuration:)`로 검증 |
| Thumbnail decode/cache | concurrent utility queue | URL+mtime+size key, 결과는 main actor로 복귀 |

- Quick Note 창 테스트는 `previewText`와 `frameAutosaveName: nil`을 주입해 실제 메모 파일과
  `ChapQuickNoteWindow` frame UserDefaults를 읽거나 쓰지 않는다.

`AppDelegate › quitApp()`은 항상 Cancel을 기본 버튼으로 한 종료 확인창을 띄우고, 사용자가 Quit을
명시적으로 선택한 경우에만 종료한다. Keep Awake가 활성 중이면 어써션을 명시적으로 해제한 뒤
종료하며, 강제 종료·크래시에서는 IOKit이 프로세스 소유 어써션을 자동 해제한다.

`ResizeContext`는 락이 없다. AXObserver 콜백과 스캔 루프가 **같은 스레드**에서 실행되기 때문이며,
이 전제를 깨는 변경(다른 큐에서 ctx 접근)은 데이터 레이스가 된다.

---

## 11. 관측성

### 11.1 통합 로그 (os.Logger)

subsystem = 번들 ID(`com.mingyupark.Chap`), category = `app` / `launcher` / `config`.

```bash
# 최근 실패만 (zsh는 log를 shadow하므로 절대경로로 호출)
/usr/bin/log show --predicate 'subsystem == "com.mingyupark.Chap" && messageType >= 16' \
  --last 1d --style compact

# 런처 전체 흐름 (debug 포함하려면 --debug)
/usr/bin/log show --predicate 'subsystem == "com.mingyupark.Chap" && category == "launcher"' \
  --last 2h --style compact --info
```

**보존 기간이 짧다 (이 기기에서 대략 1~2일).** 며칠 지난 사건은 통합 로그로 추적할 수 없다.
그래서 판정 근거를 CSV에도 남긴다.

### 11.2 리사이즈 CSV (DEBUG 빌드만)

`~/Library/Logs/Chap/resize_YYYY-MM-DD.csv`

| # | 열 | 의미 |
| --- | --- | --- |
| 1 | `timestamp` | ISO8601 (로컬 타임존) |
| 2 | `site` | 사이트 이름 |
| 3 | `type` | `url` / `app` (finder는 기록하지 않음) |
| 4 | `app_state` | `running` / `cold` |
| 5 | `attempt` | **항상 1** (레거시 열) |
| 6 | `delay` | **항상 0.00** (레거시 열) |
| 7 | `total_time` | **첫 applied(`fully`/`partial`) 리사이즈까지의 시간**. 관찰 루프 전체 길이가 아니다 |
| 8 | `result` | `fully` / `partial` / `failed` |
| 9 | `window_count` | **실행 전 baseline 창 개수**. 실패 시점의 창 수가 아니다 |
| 10 | `display` | 대상 디스플레이 이름 |
| 11 | `size` | 화면 fitting·화면별 override까지 반영해 AX에 실제 요청한 `WxH` |
| 12 | `detail` | 판정 근거 (§8), 창 상태 요약, URL 타입의 단계별 timing |

7·9번 열의 의미를 착각하면 원인을 오진한다. 특히 `total_time`은 리사이즈에 실패한 행에서는
`elapsed`(루프 전체)로 대체되지만, 성공 행에서는 첫 `fully`/`partial` 적용까지의 시간이다.
시도만 하고 readback 판정이 `failed`인 시점은 latency로 기록하지 않는다.

`detail`은 마지막 열로 나중에 추가됐다. 헤더는 파일 생성 시 한 번만 쓰므로 그 이전에 만들어진
파일에는 헤더에 `detail`이 없다. 1~11열 위치는 그대로여서 기존 분석 스크립트는 계속 동작한다.

URL 타입은 판정 근거 뒤에 다음 고정 형식의 timing suffix를 붙인다.

```text
timing baseline=0.121s launch=0.005s window_wait=1.776s ax=0.021s
pid_switches=2 first_pid_event=0.242s baseline_pid_return=1.768s
pid_path=2109>37320>2109
```

| 키 | 기준 |
| --- | --- |
| `baseline` | 현재 Chrome 프로세스 조회 + 실행 전 AX 창 스냅샷 |
| `launch` | `/usr/bin/open` Process 시작 요청이 반환될 때까지. Chrome 핸드오프 완료 시간이 아님 |
| `window_wait` | launch 반환 후 새 AX 창 감지 또는 timeout까지. PID 핸드오프·Chrome 창 생성 포함 |
| `ax` | position/size 설정 + readback 검증 |
| `pid_switches` | 폴링 중 관찰된 PID 전환 횟수 |
| `first_pid_event` | launch 반환 후 최초 PID 전환까지. 없으면 `na` |
| `baseline_pid_return` | 전환 후 실행 전 PID로 돌아오기까지. 복귀하지 않으면 `na` |
| `pid_path` | 실행 전 PID부터 관찰된 PID 순서. 콜드 스타트의 시작값은 `none` |

```bash
# 오늘 실패·부분 적용만
awk -F, '$8!="fully"' ~/Library/Logs/Chap/resize_$(date +%F).csv

# 전체 기간에서 문제 행만
grep -h -E ",(failed|partial)," ~/Library/Logs/Chap/resize_*.csv
```

---

## 12. 알려진 이슈

새 버그로 오진하지 말 것. 고칠 때는 아래 근거를 먼저 확인한다.

### 이슈 1 — 앱 최소 창 크기보다 작게 요청하면 `partial` (동작상 정상, 안내 추가됨)

Outlook을 831x519로 요청한 2건이 `partial`이었다. 앱이 자체 최소 크기로 클램프한 결과이며 버그가 아니다.
사용자가 1300x769로 올려 해소됐다. App 타입은 이제 클램프가 감지되면
(`MinimumSizeNoticePolicy`) 앱 최소 크기와 현재 설정 크기를 alert로 안내한다.
같은 launchable·크기 조합은 앱 세션당 한 번만 표시하고, 설정 크기를 바꾸면 다시 안내한다.

### 이슈 2 — Chrome `partial`의 20ms readback 경합 (관측 개선 완료)

Chrome이 비동기로 창을 정착시키는 동안 20ms 후 readback이 먼저 찍히면 `partial`이 된다.
과거에는 level만 로그에 남아 원인 구분이 불가능했다. 현재는 `detail` 열에 어느 축이 얼마나
벗어났는지 남으므로, 재발 시 근거를 갖고 판단할 수 있다.

---

## 13. 변경 시 어디를 고치나

| 바꾸려는 것 | 파일 | 함께 해야 할 것 |
| --- | --- | --- |
| 창 자격 판정, 관찰 타임아웃/정책 | `Chap/Launchers/AppLauncher.swift` | `isEligibleWindowMetadata`·`focusedFallbackDelay`는 순수 함수 → `AXBoundsResultTests.swift`에 테스트 추가 |
| Chrome 창 감지·폴링 | `Chap/Launchers/ChromeLauncher.swift` | I4 유지 (Process를 큐 밖으로 빼지 말 것) |
| bounds 적용·판정·진단 문자열 | `Chap/Launchers/LauncherUtils.swift` | 순수 함수로 유지 → 테스트 추가 |
| CSV 열 | `Chap/Launchers/ResizeLogger.swift` | 열은 **끝에만** 추가. 기존 위치 유지 + `ARCHITECTURE.txt`·§11.2 갱신 |
| 단축키 등록·키보드 배열 변경 | `Chap/GlobalHotKeyManager.swift` | I13 + §4 유지, `GlobalHotKeyManagerTests` |
| 메뉴·권한·창 관리 | `Chap/AppDelegate+Menu.swift`·`+Lifecycle.swift`, `AccessibilityStateController.swift` | §3·§4 갱신 |
| 크기/좌표 계산, 디스플레이 매칭 | `ChapCore/WindowGeometry.swift`·`DisplayMatching.swift` | 순수 코어로 분리 → `ValidationTests`/`GeometryTests` |
| config 스키마 | `ChapCore/Models.swift` | decode 폴백 유지 + `ModelTests` round-trip + `ARCHITECTURE.txt` |
| 저장/백업/마이그레이션 | `ChapCore/ConfigStore.swift` | `ConfigStoreTests` |
| 검증 규칙 | `ChapCore/ConfigValidation.swift` | `ConfigValidationTests`. UI·AppDelegate 두 경로가 같은 함수를 쓰는지 확인 |
| Import 정규화 | `ChapCore/ImportNormalization.swift` | `ImportNormalizationTests` |
| UI | `Chap/Views/` | 테스트 대상 아님. 로직은 ChapCore로 내릴 것 |

검증 명령 (좁은 것부터):

```bash
xcrun swift-format lint --recursive --strict Sources Tests
xcodebuild -scheme Chap -configuration Debug -destination "platform=macOS" test
```

`swift test`는 쓸 수 없다 (`Package.swift`가 없다). 파일을 추가/삭제/이동했으면 `xcodegen generate` 후
`ARCHITECTURE.txt`를 갱신한다 (`.harness/shared/rules/architecture-docs.md`).


## 2026-08 AX 안정화 실행 보충

### Accessibility system prompt가 Welcome에 종속되지 않는 이유

`AccessibilityStateController › start()`는 `refresh(reason:"launch")`와 observer 등록을 마친 뒤
main run loop에 `requestSystemPromptAtLaunch()`를 예약한다. interactive 실행이고 아직 trusted가
아니면 `AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt: true])`를 정확히 한 번 요청하고
30초 grant polling을 시작한다. `showWelcomeWindow()` 뒤의
`requestSystemPromptAfterOnboarding()`은 fallback 경로이며, `didRequestSystemPrompt`가 이미 요청된
경우 중복 호출하지 않는다. 따라서 `guideDisabled=true`도 prompt 요청을 막지 않는다.

### 모든 URL/App 리사이즈의 공통 종점

Chrome/App이 새 창을 식별한 뒤에는 같은 `LauncherUtils › axApplyBounds`로 들어간다.
각 AX app/window element에 2초 messaging timeout을 걸기 때문에 응답 없는 대상 앱이 관찰 루프를
시스템 기본 timeout만큼 멈추게 하지 않는다.

```
axApplyBounds(window, targetPosition, targetSize)
├─ AXMinSize → AXMinimumSize 읽기
│   └─ target보다 크면 notes += minSize=WxH
├─ app.AXEnhancedUserInterface 읽기
│   └─ true면 false로 전환, notes += enhancedUI=disabled
├─ set size(targetSize)
├─ set position(targetPosition)
├─ set size(targetSize)
├─ 20ms 대기 → actualPosition / actualSize readback
├─ actual size가 target과 4pt 초과 차이인가?
│   ├─ no  → 기존 targetPosition으로 판정
│   └─ yes → actual size 기준으로 중앙을 보존한 position 재적용
│             notes += recentered=(x y) → 20ms 대기 → 재-readback
├─ 원래 EnhancedUI가 true였을 때만 true로 복원
└─ 최종 readback으로 AXBoundsResult level 판정
```

`size → position → size` 순서는 화면 사이 창 이동에서 중요하다. macOS가 첫 size를 **현재 화면**의
가시 영역에 맞춰 clamp할 수 있으므로, position으로 목표 화면에 옮긴 뒤 목표 size를 다시 적용한다.
실제 size가 앱의 minimum size 때문에 달라지면 center 보정은 위치만 바로잡으며, size readback은
여전히 다르므로 level은 `partial`이다. 이는 성공을 과장하지 않는 의도된 동작이다.

### 진단 해석

`ResizeLogger`의 `detail`은 기본 `posReq/posAct/sizeReq/sizeAct/posErr/sizeErr` 뒤에 공백으로
notes를 붙인다. 다음 token은 조건부다.

| token | 의미 | 없을 때 |
| --- | --- | --- |
| `enhancedUI=disabled` | 대상 앱이 Enhanced UI를 켜서 Chap이 리사이즈 중 껐다가 복원함 | 기능이 빠진 것이 아니라 대상 앱이 해당 상태가 아니었음 |
| `minSize=WxH` | AX가 노출한 minimum size가 요청 size보다 큼 | 앱이 minimum attribute를 안 주거나 요청이 minimum 이상 |
| `recentered=(x y)` | 실제 clamp size로 요청 중앙을 유지하도록 position을 재적용함 | size가 요청과 같거나 4pt tolerance 안 |

App 적용 로그의 `id=`는 public `CGWindowListCopyWindowInfo`의 `pid + frame` 매칭 결과이며, 실패하면
CFHash 기반 파생 id다. 이 id는 진단용이며 Chrome relaunch 경계를 넘는 identity는 아니다.
