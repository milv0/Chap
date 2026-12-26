import SwiftUI

struct QAView: View {
    @State private var isEnglish = false

    private var sections: [(String, [(String, String)])] {
        isEnglish ? englishSections : koreanSections
    }

    // MARK: - Korean

    private let koreanSections: [(String, [(String, String)])] = [
        (
            "설치 & 권한",
            [
                (
                    "앱을 처음 실행했는데 단축키가 안 먹어요.",
                    "단축키에는 접근성 권한이 필요하지 않습니다. Chap을 재시작한 뒤에도 안 되면 다른 앱이 같은 Option 조합을 사용 중인지 확인해주세요."
                ),
                (
                    "접근성 권한을 허용했는데 리사이즈가 안 돼요.",
                    "Chap은 앱 시작, 메뉴 열기, Settings 열기, URL/App 실행 전에 권한을 다시 확인합니다. 권한 안내 직후에는 30초 동안 자동으로 허용 여부를 감지합니다."
                ),
                (
                    "Chrome이 없으면 사용 못 하나요?",
                    "URL 타입만 Chrome이 필요합니다. App, Finder 타입은 Chrome 없이도 사용 가능합니다."
                ),
                (
                    "Chrome 또는 Finder 권한 요청이 뜨는 이유는?",
                    "URL 창 재사용은 Chap이 만든 Chrome 창 ID를 확인하고 제어하며, Finder 타입은 폴더 창을 열기 위해 자동화를 사용합니다. 각 기능을 처음 사용할 때 macOS가 해당 앱 제어 권한을 요청할 수 있습니다."
                ),
                (
                    "macOS 버전 요구사항이 뭔가요?",
                    "macOS 14.0 (Sonoma) 이상이 필요합니다."
                ),
            ]
        ),
        (
            "단축키",
            [
                (
                    "단축키는 어떻게 설정하나요?",
                    "Settings → Launchers에서 각 사이트의 Shortcut 칸에 원하는 키 하나를 입력하면 됩니다. 예: T 입력 → ⌥T로 실행. Quick Note, Cover Screens, Center Window에 배정된 키는 런처에 쓸 수 없고, 충돌하면 빨간 안내가 나옵니다."
                ),
                (
                    "단축키를 안 넣어도 되나요?",
                    "네. 단축키 없이도 메뉴바 아이콘 클릭으로 실행할 수 있습니다."
                ),
                (
                    "같은 단축키를 두 개 사이트에 설정하면?",
                    "중복 경고가 뜨고 저장되지 않습니다. 다른 키를 사용해주세요."
                ),
                (
                    "⌥., ⌥, 는 바꿀 수 있나요?",
                    "아니요. ⌥.(메뉴 열기)와 ⌥,(설정 열기)는 시스템 단축키로 고정입니다."
                ),
                (
                    "⌥/는 뭔가요?",
                    "Center Window입니다. 어느 앱이든 맨 앞 창을 지금 크기 그대로, 마우스가 있는 화면 가운데로 옮깁니다(창이 화면보다 크면 화면에 맞게 줄입니다). 메뉴바 메뉴의 Center Window도 같습니다. 창을 옮기는 데 손쉬운 사용 권한을 쓰고, 창 내용은 읽지 않습니다. 키는 Settings → Tools에서 바꾸거나 끌 수 있고, 예전부터 ⌥/를 쓰던 런처가 있으면 런처가 먼저입니다."
                ),
            ]
        ),
        (
            "사이트 설정",
            [
                (
                    "URL을 열면 주소창이 없는 이유는?",
                    "Chrome의 --app 모드로 실행되기 때문입니다. 웹앱처럼 깔끔하게 사용할 수 있습니다."
                ),
                (
                    "\"Reuse Existing Window\"는 어떻게 동작하나요?",
                    "활성화 후 해당 항목을 처음 실행하면 Chap이 새 Chrome --app 창을 열고 그 창 ID를 항목별로 기억합니다. 다음 실행부터는 Chap이 직접 만든 그 창만 앞으로 가져와 설정한 크기와 위치를 다시 적용합니다."
                ),
                (
                    "이미 열어둔 일반 Chrome 탭도 재사용하나요?",
                    "아니요. URL, 창 제목, 현재 활성 창으로 사용자 탭을 검색하지 않습니다. 다른 Chrome 작업 창이 이동하지 않도록 Chap이 해당 항목으로 직접 만든 창만 재사용합니다."
                ),
                (
                    "재사용 창 연결은 언제 초기화되나요?",
                    "창을 닫거나 Chrome을 재시작하거나 URL을 변경하거나 재사용 옵션을 끄면 초기화됩니다. 연결 정보는 현재 Chap 실행 중에만 유지되므로 Chap을 재시작한 뒤 첫 실행에서는 새 창을 만들고 다시 연결합니다."
                ),
                (
                    "윈도우가 항상 화면 가운데 열려요. 위치를 바꿀 수 있나요?",
                    "일반 Launchable은 선택한 디스플레이 중앙에 자동 배치됩니다."
                ),
                (
                    "특정 모니터에서 열리게 하려면?",
                    "설정의 Display 목록에서 원하는 모니터를 선택하거나 Preview의 배치도에서 화면을 클릭하세요. Follow Cursor 토글은 마우스 커서가 있는 화면에 열립니다. Follow Cursor가 켜진 동안 Display 목록은 비활성화되며, Preview에서 화면을 눌러 화면별 크기는 계속 편집할 수 있습니다."
                ),
                (
                    "같은 URL/앱을 두 번 등록하면?",
                    "중복 경고가 뜨고 저장되지 않습니다."
                ),
            ]
        ),
        (
            "설정 & 저장",
            [
                (
                    "수정한 내용은 어떻게 저장하나요?",
                    "입력하는 동안 변경 내용이 자동 저장됩니다. 바로 저장하려면 ⌘S를 누르세요."
                ),
                (
                    "사이트를 빠르게 추가하려면?",
                    "⌘N을 누르면 새 사이트가 추가되고 Name 필드에 자동 포커스됩니다."
                ),
                (
                    "설정 파일은 어디에 있나요?",
                    "~/.chap.json에 저장됩니다. 수동 편집도 가능하며, 앱 재시작 시 반영됩니다."
                ),
                (
                    "설정을 날렸어요. 복구할 수 있나요?",
                    "~/.chap.json.bak에 자동 백업이 있습니다. 이 파일을 ~/.chap.json으로 복사하면 복구됩니다."
                ),
                (
                    "다른 컴퓨터로 설정을 옮기려면?",
                    "Settings → General 아래 More → Export…로 Launchers·General·Appearance·Notch·Trackpad·Tools 설정을 JSON 파일에 저장하고, 다른 컴퓨터에서 Import하면 됩니다. JSON 파일을 설정 창에 드래그앤드랍해도 됩니다. 저장하지 않은 변경이 있으면 덮어쓰기 전에 확인합니다."
                ),
            ]
        ),
        (
            "디스플레이 & 리사이즈",
            [
                (
                    "멀티 모니터에서 어떤 화면에 열리나요?",
                    "사이트별로 디스플레이를 지정할 수 있습니다. Follow Cursor를 선택하면 마우스 커서가 있는 화면에 열리고, 다시 누르면 현재 프리뷰 또는 커서 화면으로 고정됩니다."
                ),
                (
                    "Size Preset은 어떻게 동작하나요?",
                    "Size Preset 아래 창 모양 썸네일을 누르면 됩니다(마우스를 올리면 미리보기에 먼저 보입니다). 윗줄 가로형은 Compact, Standard, Comfortable, Wide, Workspace, Max, 아랫줄 세로형은 Sidebar(채팅·메모), Tall, Document(PDF·문서), Half(화면 반쪽, 높이 꽉 채움)와 Custom입니다. 하나를 고르면 실행할 때 화면 크기에 맞춰 다시 계산됩니다. Max는 메뉴 막대와 Dock을 뺀 높이를 꽉 채우므로 위아래 여백이 없습니다(너비는 94%). Width나 Height를 직접 수정하면 Custom으로 바뀌고 그 값이 저장됩니다. Focus는 2.19.2에서 목록에서 빠졌지만 이미 고른 항목은 같은 크기로 열립니다."
                ),
                (
                    "Follow Cursor에서 외장 모니터를 쓰면 프리셋 크기 기준은 뭔가요?",
                    "Follow Cursor는 창을 커서가 있는 화면에 띄우지만, 기본 프리셋 크기는 내장 디스플레이 기준으로 계산한 뒤 대상 화면에 맞게 줄입니다. Follow Cursor 중 Preview의 배치도에서 모니터를 클릭하면 커서 추적은 유지한 채 그 화면의 Size Preset 또는 Custom 크기를 따로 편집·저장할 수 있습니다. 일반 모드에서 Preview 배치도를 클릭하면 그 화면이 항목의 대상 디스플레이로 선택됩니다. 프리뷰 창 중앙에는 현재 프리셋 또는 Custom 이름이 표시됩니다."
                ),
                (
                    "새 항목을 추가하면 어떤 프리셋이 기본인가요?",
                    "URL은 Standard, App은 Comfortable, Finder는 Compact로 시작합니다. 이후 사용자가 바꿔 저장한 프리셋은 앱을 재시작해도 그대로 유지됩니다."
                ),
                (
                    "Guide Window가 뭔가요?",
                    "사이트 실행 시 윈도우가 열릴 위치를 반투명 테두리로 미리 보여주는 기능입니다. Settings → General → Launching의 \"Guide Window\" 스위치로 켜고 끌 수 있습니다."
                ),
                (
                    "윈도우 크기가 모니터보다 크면 어떻게 되나요?",
                    "자동으로 모니터 크기에 맞게 축소됩니다."
                ),
            ]
        ),
        (
            "기타",
            [
                (
                    "Dock에 아이콘이 안 보여요.",
                    "정상입니다. Chap은 메뉴바 전용 앱으로, Dock에 표시되지 않습니다."
                ),
                (
                    "Chap의 색을 바꿀 수 있나요?",
                    "네. Settings → Appearance → Accent Color에서 일곱 색 중 하나를 고르세요(기본은 블루. 크림슨은 경고용 빨강과 헷갈리지 않게 더 깊은 빨강입니다). 버튼·선택 표시·노치 아이콘·Keep Awake 다이얼과 상태바 아이콘이 그 색을 씁니다. Notch Glow를 Accent로 두면 빛도 그 색 계열로 흐릅니다. 물범과 물 색, 앱 아이콘, Colorful 빛은 그대로입니다."
                ),
                (
                    "앱을 완전히 삭제하려면?",
                    "Settings → General 아래 More 메뉴 → Uninstall을 선택하면 설정 파일과 함께 삭제됩니다."
                ),
                (
                    "버그를 신고하려면?",
                    "Settings → General 아래 More 메뉴 → Report Bug...를 선택하면 GitHub 이슈 페이지가 열립니다."
                ),
                (
                    "앱이 갑자기 단축키에 반응을 안 해요.",
                    "Chap을 재시작해 단축키를 다시 등록하세요. 계속 안 되면 다른 앱이 같은 Option 조합을 먼저 등록했는지 확인해주세요."
                ),
            ]
        ),
        (
            "Text Tools",
            [
                (
                    "노치에서 JSON 정리나 Base64 변환을 할 수 있나요?",
                    "Settings → Notch → Slots에서 Text Tools를 칸에 놓으세요. 노치의 입력칸에 시각이나 JSON을 붙여 넣으면(⌘V) 바꾼 결과를 보여 주고, 결과 줄을 누르면 복사됩니다. 시각은 고른 시간대별 시각과 유닉스 초로(`2026 1226 05:00`처럼 띄어 써도 읽습니다), 유닉스 시간은 날짜로, JSON은 정리본과 한 줄 압축본으로 바꿉니다. 시간대는 Settings → Tools → Text Tools에서 고릅니다. 인터넷을 쓰지 않고 아무것도 저장하지 않습니다."
                )
            ]
        ),
        (
            "노치 활동",
            [
                (
                    "노치 양옆으로 잠깐 뭔가 펼쳐졌다 사라져요.",
                    "노치 활동입니다. 전원을 꽂거나 뺄 때, 노치 칸에 놓인 선반에 새 스크린샷이나 다운로드가 들어올 때, 트랙패드 가장자리로 음량·밝기를 바꿀 때 노치 양옆으로 잠깐 펼쳐져 알려 주고 다시 접힙니다. 스크린샷·다운로드 알림을 누르면 Finder에서 그 파일을 보여 줍니다. 도커가 열려 있거나 노치가 없는 화면에서는 나오지 않습니다. 권한이 필요 없고, Settings → Notch → Notch Activity에서 종류별로 끌 수 있습니다."
                ),
                (
                    "노치 왼쪽에 번개와 시간이 보여요.",
                    "Keep Awake가 켜져 있다는 표시이고, 숫자는 남은 시간입니다(3h, 45m). 타이머가 돌고 있으면 그 자리에 타이머 남은 시간이 먼저 보입니다. 마우스를 올리면 도커가 열립니다."
                ),
            ]
        ),
        (
            "트랙패드",
            [
                (
                    "트랙패드 가장자리로 음량·밝기를 바꾸려면?",
                    "Settings → Trackpad의 Edge Controls에서 Always를 고르세요(처음에는 Off입니다). Hold ⌥를 고르면 ⌥ Option을 누른 채 들어올 때만 동작해서 실수로 바뀔 일이 거의 없습니다. 손가락을 트랙패드 밖(노트북 몸체)에서 왼쪽이나 오른쪽 가장자리로 밀어 넣은 뒤 바로 위아래로 움직이면 됩니다. 기본은 왼쪽이 밝기, 오른쪽이 음량이고, 위로 올리면 커지고 내리면 작아집니다. 조절하는 동안 커서는 멈추고 노치 아래에 막대가 뜹니다."
                ),
                (
                    "타이핑하다 손바닥이 닿으면요?",
                    "트랙패드 안쪽에서 시작한 터치, 두 손가락 터치, 키를 막 누른 직후의 터치는 무시합니다. 그래도 잘못 움직이면 Touch Guard를 Strong으로 바꾸거나(가장자리에 더 가깝게 닿아야 하고 타이핑 뒤 더 오래 기다립니다), Edge Controls를 Hold ⌥로 바꾸세요."
                ),
                (
                    "권한이 필요한가요?",
                    "아니요. Chap은 손가락 위치만 읽고 아무것도 저장하지 않으며, 키보드는 마지막으로 누른 뒤 지난 시간만 봅니다. 트랙패드를 읽는 방법은 Apple이 공개하지 않은 것이라 macOS가 바뀌면 쓸 수 없게 될 수 있습니다. 그때는 Settings → Trackpad에 이 Mac에서 쓸 수 없다고 나오고 나머지 기능은 그대로입니다."
                ),
            ]
        ),
        (
            "노치 런처 & Chap Drop",
            [
                (
                    "노치 런처는 어떻게 여나요?",
                    "늘 켜져 있어 따로 켤 필요가 없습니다. 노치에 마우스를 올리면 열립니다. 노치가 없는 Mac에서는 메뉴 막대 위쪽 가운데에 포인터를 두면 같은 도커가 열립니다(열기 전에는 그 자리에 아무 창도 없어 메뉴 막대 클릭을 가리지 않습니다). 칸과 띠 아이콘은 Settings → Notch, 모양과 빛은 Settings → Appearance에서 정합니다. 상태바 메뉴와 Option 단축키도 그대로 동작합니다."
                ),
                (
                    "노치 왼쪽의 물범은 뭔가요?",
                    "Chap입니다. 이 아기 물범이 바로 Chap이에요(앱 아이콘과 같은 그림입니다). 노치 왼쪽 검정 띠에 엎드려 있고, 노치를 열면 꼬리를 까딱합니다(동작 줄이기가 켜져 있으면 가만히 있습니다). Keep Awake를 켜면 뛰어올라 물속으로 첨벙 뛰어들었다 다시 올라오고, Keep Awake가 켜져 있는 동안 꼬리를 흔듭니다. To-do를 체크하면 꼬리를 한 번 까딱합니다. 장식이라 눌러도 아무 일도 일어나지 않습니다."
                ),
                (
                    "Screenshots·Downloads 칸을 접을 수 있나요?",
                    "네. 칸에 마우스를 올리면 제목 오른쪽 끝에 접기 버튼이 나타납니다(제목 우클릭 → Collapse도 됩니다). 접은 칸은 노치 왼쪽 검정 띠에 작은 흰 아이콘으로 올라갑니다(오른쪽의 Drop·Mirror·Quick Note·Cover Screens와 짝을 이룹니다). 스크린샷이 하나도 없으면 Screenshots 칸은 저절로 접혀 있다가 스크린샷을 찍으면 펼쳐집니다. 도커는 남은 칸에 맞춰 줄어들고, 아이콘을 누르면 다시 펼쳐집니다. 접어 둔 칸은 10분 안에 찍은 스크린샷이나 받은 파일이 있으면 노치를 열 때 저절로 펼쳐집니다(접은 설정은 그대로이고, 다시 접으면 다음 파일까지 기다립니다)."
                ),
                (
                    "To-do 칸은 어떻게 쓰나요?",
                    "Settings → Notch에서 To-do를 3~6번 칸에 놓으세요. 비어 있으면 가운데 Add to-do(또는 빈 칸 아무 데나)를, 항목이 있으면 맨 아래 Add를 눌러 입력하고 Enter로 추가하면 다음 항목을 바로 이어 쓸 수 있습니다. 동그라미를 누르면 체크되고(자리는 그대로), 문구를 더블클릭하면 고칩니다. 줄에 마우스를 올리면 오른쪽 끝에 나오는 ×를 눌러(또는 우클릭) 지우고, 끝낸 항목이 있으면 칸에 마우스를 올렸을 때 제목 옆에 나오는 Clear(또는 제목 우클릭 → Clear Completed)로 한 번에 지웁니다. 일부만 비웠다면 잠깐 Undo로 되돌릴 수 있습니다. 모두 끝내면 \"All done.\"이 나오고 Back으로 목록을 다시 보거나 Clear로 비웁니다. 한눈에 보이도록 최대 4개까지 담고, 꽉 차면 완료 항목을 지워 자리를 만드세요. 이 Mac에만 저장됩니다(권한·동기화 없음)."
                ),
                (
                    "노치 아래 CPU·메모리·저장 공간 줄은 뭔가요?",
                    "도커 맨 아래 얇은 한 줄에 CPU·메모리·저장 공간(시동 디스크) 사용률과, \"9.8 of 16 GB · 312 GB free\"처럼 쓰는 메모리와 남은 공간을 보여 줍니다. 85%를 넘으면 막대가 주황으로 바뀌고, 도커가 좁으면 글자부터 줄여 한 줄에 맞춥니다. 노치가 열려 있는 동안만 CPU·메모리는 2초마다, 저장 공간은 30초마다 macOS 공개 API로 읽고, 닫히면 멈춥니다. 권한이 필요 없고 아무것도 기록하지 않습니다. Storage를 누르면 시스템 설정의 저장 공간이 열려 macOS 권장 사항으로 공간을 정리할 수 있습니다(Chap은 파일을 지우지 않습니다). 칸을 쓰지 않으며, Settings → Notch → CPU, Memory & Storage에서 끌 수 있습니다."
                ),
                (
                    "메뉴 막대 물범이 꼬리를 흔들어요.",
                    "Wag With CPU를 켜 둔 상태입니다. RunCat처럼 Mac이 바쁠수록 Chap이 꼬리를 빨리 흔들고, CPU가 10% 아래면 쉽니다. 2초마다 CPU만 재고, 권한이 필요 없고 아무것도 기록하지 않습니다. 한가할 때는 느리게, Mac이 아주 바쁠 때(75% 이상)만 가장 빠르게 몸을 들썩입니다. Settings → Tools → Menu Bar에서 물범 아이콘을 고른 뒤 켜고 끌 수 있습니다."
                ),
                (
                    "Quick Note는 언제 저장되나요?",
                    "입력하는 동안 자동으로 저장되고, 메모 밖 다른 곳을 누르거나 다른 앱으로 가면 커서가 풀리면서 바로 저장됩니다. 메모 오른쪽 아래에 \"Saved · 6:12 PM\"처럼 마지막 저장 시각(오늘이 아니면 날짜)이 작게 보입니다. 메모 아이콘을 누르거나 ⌥N을 누르면 노치 바로 아래에 메모 창이 붙어서 열립니다(단축키는 Settings → Tools에서 바꾸거나 끌 수 있습니다). 그다음 원하는 곳으로 옮길 수 있습니다. Esc를 누르면 창이 닫히고, 그때까지 쓴 내용은 먼저 저장됩니다. 메모는 일곱 페이지라 위쪽 빨주노초파남보 점을 누르거나 ⌘1–⌘7로 바꿔 따로 쓸 수 있고, 다음에 열면 마지막 페이지가 열립니다. 글이 있는 페이지는 꽉 찬 점, 빈 페이지는 테두리만 있는 점으로 보입니다."
                ),
                (
                    "Quick Note를 실수로 지웠어요.",
                    "Chap은 메모를 덮어쓰기 전에 이전 내용을 백업합니다(최대 10분에 한 번, 긴 메모가 절반 넘게 줄면 바로). 메모 창 도구 줄의 시계 아이콘(Show Backups)을 누르면 백업 폴더가 열리고, 페이지마다 최근 10개가 시각 이름으로 남아 있습니다(2번 페이지는 QuickNote 2-로 시작합니다). 메모 파일을 읽을 수 없게 되면 Chap은 그 파일을 빈 메모로 덮어쓰지 않고 같은 폴더에 따로 옮겨 둡니다."
                ),
                (
                    "노치의 숫자·글자 키캡은 무엇인가요?",
                    "⌥ 단축키입니다. 읽기 쉽게 키만 보여 주며, 키캡이 1이면 ⌥1을 누르면 됩니다. 마우스를 올리면 전체 조합이 툴팁으로 보입니다."
                ),
                (
                    "타이머는 어떻게 쓰나요?",
                    "메뉴바 Timer에서 길이를 고르거나, 노치 Keep Awake 칸에서 제목 줄의 타이머 아이콘을 누르세요(트랙패드 두 손가락 가로 스와이프로도 바뀝니다). 다이얼을 끌어 5분부터 1시간까지 맞춘 뒤 가운데 Start를 누르면 됩니다. 도는 동안 노치가 접혀 있으면 노치 왼쪽에 남은 시간이 보이고, 끝나면 소리와 함께 Time's up이 뜹니다. 타이머는 하나만 돌고 Chap을 끄면 사라지며, Mac을 깨워 두지는 않습니다(그건 Keep Awake가 합니다)."
                ),
                (
                    "노치 위젯 칸은 어떻게 바꾸나요?",
                    "Notch 탭 Slots에 있는 6칸에 위젯을 드래그하세요. 앞 두 칸은 Screenshots(1번)·Downloads(2번) 자리로 고정되어 있어 옮길 수 없고, 눌러서 켜고 끄기만 합니다(접으면 노치 왼쪽 띠 아이콘이 되므로 펼쳐지는 자리도 왼쪽입니다). 나머지 네 칸에 Launchers, Apps, Keep Awake(화면 깨워 두기와 Timer를 한 다이얼에서 전환), To-do, System 중 넷을 놓습니다. 위젯이 다섯이라 남는 하나는 Add 줄에 있고, 끌어다 놓으면 그 칸의 위젯과 자리를 바꿉니다. Launchers는 Sites·Finder 목록을 한 칸에 두고 제목 줄 아이콘, 제목 줄 빈 자리 클릭, 트랙패드 두 손가락 가로 스와이프로 바꿔 봅니다(마지막 탭을 기억합니다). Apps는 앱 아이콘 격자입니다. 고른 탭 이름은 눌러도 아무 일이 없고, 마우스를 올리면 뒤에 보이는 ›를 눌러야 그 설정이 열립니다. 예전 Sites·Finder·Workspaces 칸은 같은 자리에서 Launchers·Apps로 바뀝니다. 슬롯의 context menu와 VoiceOver actions로도 배치하거나 비울 수 있습니다."
                ),
                (
                    "Custom과 Glass의 차이는?",
                    "Custom은 macOS 14 이상에서 색상과 불투명도를 조절합니다. Glass는 macOS 26 이상에서 Apple Liquid Glass를 사용합니다. 모양(System/Light/Dark)을 고를 수 있고, System은 macOS 테마를 따릅니다. 어떤 배경에서도 글자가 읽히도록 유리는 늘 Regular 재질입니다."
                ),
                (
                    "노치가 빛나는 건 뭔가요?",
                    "Notch Glow입니다. Keep Awake나 타이머가 시작하고 끝날 때 노치 둘레가 한 번 빛나고, 타이머가 다 되면 더 밝고 길게 빛납니다. 계속 켜져 있지는 않습니다. Also Glow When에서 노치에 놓인 선반에 새 스크린샷·다운로드가 들어올 때(New Files)와 런처가 창을 제자리에 맞출 때(Windows)도 한 번 빛나게 할 수 있습니다. 파일을 노치로 끌어오는 동안 도커 테두리가 빛납니다. Settings → Appearance → Notch Glow의 스위치로 끄고, Glow Color에서 Colorful(여러 색)과 Accent(대표 색) 중에서 고를 수 있습니다. 손쉬운 사용의 동작 줄이기를 켜면 나오지 않습니다."
                ),
                (
                    "Chap Drop은 어떻게 쓰나요?",
                    "파일을 노치나 우측 Drop 배지로 끌면 메인 도커에 반투명 Drop here 레이어가 나타납니다. Chap은 파일을 복사하지 않고 원본을 기억합니다. 원본을 옮기거나 이름을 바꿔도 따라가고, 연결된 디스크에서 원본을 지우면 Drop에서도 사라집니다. 외장 디스크를 잠시 빼면 항목을 숨긴 채 기억하고, 다시 연결하면 돌아옵니다. 브라우저에서 끌어온 이미지처럼 임시 위치의 파일만 ~/Library/Application Support/Chap/Drop/에 복사해 둡니다. Drop에서 지워도 원본은 지워지지 않습니다. 하단 파일 행에서 열기, 다른 앱으로 드래그, 삭제가 가능합니다."
                ),
                (
                    "Screenshots 위젯은 파일을 옮기나요?",
                    "아니요. macOS의 현재 스크린샷 저장 폴더에서 최신 이미지를 최대 12개(한 번에 네 개, 나머지는 스크롤) 읽어 보여줄 뿐이며 원본을 이동하거나 복제하지 않습니다. Screenshots 제목을 누르면 그 폴더가 Finder에서 Standard 크기로 화면 가운데에 열립니다(Downloads 제목도 같습니다). 저장 폴더는 Settings → Notch → Screenshot Folder에 보이며, Change…를 누르면 macOS 스크린샷 앱이 열립니다. 옵션 → 기타 위치…(Other Location…)에서 폴더를 고르거나 새로 만들면 Chap이 그대로 따라갑니다. 데스크톱에 저장하면 그곳의 다른 이미지도 함께 보이므로 스크린샷 전용 폴더를 추천합니다."
                ),
                (
                    "URL/App/Finder 항목은 몇 개까지 추가되나요?",
                    "상태바 메뉴와 노치 한 칸을 짧고 예측 가능하게 유지하기 위해 URL·Finder는 최대 네 개, App은 노치에서 아이콘 격자(4개까지 2열, 5~6개 3열)로 보여 최대 여섯 개까지 허용합니다. 각 타입의 한도는 서로 독립적입니다."
                ),
            ]
        ),
        (
            "Keep Awake & 메뉴",
            [
                (
                    "Keep Awake는 어떻게 쓰나요?",
                    "메뉴바 아이콘 클릭 → Keep Awake에서 30분/1시간/4시간/8시간/12시간 중 하나를 고르면 그 시간 동안 화면이 꺼지지 않습니다. 시스템 잠자기(로그아웃)는 막지 않고 화면 꺼짐만 방지합니다."
                ),
                (
                    "세션을 끄고 싶으면?",
                    "메뉴에서 Keep Awake를 다시 열면 남은 시간과 함께 Turn Off 항목이 보입니다. 클릭하면 즉시 해제됩니다."
                ),
                (
                    "노치의 Keep Awake 다이얼은 어떻게 쓰나요?",
                    "Settings → Notch에서 Keep Awake를 3~6번 칸에 놓으세요. 다이얼의 호를 끌어 1~12시간을 고르고(마지막 값을 기억합니다) 가운데 원을 누르면 켜집니다. 켜진 동안 호가 남은 시간만큼 줄어들고, 가운데를 다시 누르면 끕니다. 메뉴의 Keep Awake와 같은 세션입니다."
                ),
                (
                    "Chap을 종료하거나 재시작하면 세션은?",
                    "Quit을 선택하면 항상 종료 확인창이 나타나며 Cancel이 기본 선택입니다. Quit을 명시적으로 선택하면 종료하고, Keep Awake가 활성 중이었다면 세션도 함께 해제됩니다. 다음 실행 시 Keep Awake는 꺼진 상태로 시작합니다."
                ),
                (
                    "켜고 끌 때 화면 가운데에 뜨는 물범은 뭔가요?",
                    "세션이 시작·종료(수동 해제 또는 자동 만료)될 때마다 잠깐 표시되는 알림입니다. Chap(물범)이 켤 때는 깨어서 꼬리를 들고, 끌 때는 눈을 감고 z를 띄웁니다. 노치가 있는 내장 화면 가운데에만 뜹니다. 짧은 알림음도 함께 재생되며, 활성 중에는 상태바 아이콘도 대표 색(Settings → Appearance → Accent Color)으로 바뀝니다."
                ),
                (
                    "자리 비울 때 화면을 가릴 수 있나요?",
                    "⌥L을 누르거나, 메뉴바 아이콘 → Cover Screens, 또는 노치 검정 띠 오른쪽 끝의 달 아이콘을 누르면 연결된 모든 화면이 검정으로 덮입니다. 돌아올 때는 ⌥(Option)만 한 번 눌렀다 떼세요. 잊었다면 아무 키나 빠르게 10번 누르면 걷힙니다. ⌥L 단축키와 시계 아래에 띄울 문구(예: \"10분 뒤에 돌아와요\")는 Settings → Tools → Cover Screens에서 정합니다. 화면이 여러 개면 시계는 MacBook 화면에 두고, 다른 화면에서는 물범이 가끔 꼬리를 까딱하며 화면보호기처럼 천천히 떠다닙니다(동작 줄이기가 켜져 있으면 가운데에 가만히 있습니다). 덮여 있는 동안에는 화면이 꺼지지 않으며, Keep Awake를 켜지 않아도 되고 Keep Awake 시간이 끝나도 가림막은 그대로입니다. 돌아오면 화면 가운데에 \"Welcome back\"이 잠깐 뜹니다."
                ),
                (
                    "Cover Screens가 화면을 잠그는 건가요?",
                    "아닙니다. 가림막일 뿐이고 암호를 묻지 않습니다. Chap이 종료되면 걷히고, 화면 공유나 녹화에는 덮인 검정이 그대로 담깁니다. 자리를 길게 비우거나 보안이 필요하면 macOS 화면 잠금(⌃⌘Q)을 쓰세요."
                ),
                (
                    "메뉴에 있는 사이트 목록을 줄이고 싶어요.",
                    "Settings → Tools → Menu Bar의 Menu Sections에서 URL/App/Finder 체크를 끄면 그 타입의 메뉴 섹션을 숨길 수 있습니다."
                ),
                (
                    "섹션을 숨기면 그 사이트들은 단축키로도 실행 안 되나요?",
                    "아니요. 숨긴 섹션도 설정된 ⌥ 단축키로는 계속 실행됩니다. 메뉴 목록에서만 안 보일 뿐입니다."
                ),
            ]
        ),
    ]

    // MARK: - English

    private let englishSections: [(String, [(String, String)])] = [
        (
            "Installation & Permissions",
            [
                (
                    "Shortcuts don't work after first launch.",
                    "Shortcuts do not require Accessibility permission. Restart Chap, then check whether another app is using the same Option combination."
                ),
                (
                    "I granted Accessibility permission, but resizing still doesn't work.",
                    "Chap checks permission on launch, menu open, Settings open, and URL/app launch. After a permission prompt, it watches for approval for 30 seconds."
                ),
                (
                    "Do I need Chrome to use Chap?",
                    "Only the URL type requires Chrome. App and Finder types work without Chrome."
                ),
                (
                    "Why does Chrome or Finder ask for permission?",
                    "URL window reuse uses automation to verify and control the Chrome window ID created by Chap, while the Finder type uses it to open folder windows. macOS may ask for permission the first time you use either feature."
                ),
                (
                    "What macOS version is required?",
                    "macOS 14.0 (Sonoma) or later is required."
                ),
            ]
        ),
        (
            "Shortcuts",
            [
                (
                    "How do I set up shortcuts?",
                    "In Settings → Launchers, enter a single key in each site's Shortcut field. For example: enter T → press ⌥T to launch. Keys assigned to Quick Note, Cover Screens, or Center Window cannot be used by a launcher; a conflict shows a red warning."
                ),
                (
                    "Is a shortcut required?",
                    "No. You can also launch sites by clicking the menubar icon."
                ),
                (
                    "What if I assign the same shortcut to two sites?",
                    "A duplicate warning appears and it won't be saved. Use a different key."
                ),
                (
                    "Can I change ⌥. and ⌥, shortcuts?",
                    "No. ⌥. (open menu) and ⌥, (open settings) are fixed system shortcuts."
                ),
                (
                    "What does ⌥/ do?",
                    "It's Center Window. It moves the front window of any app, at its current size, to the middle of the screen under the pointer (a window bigger than the screen shrinks to fit). Center Window in the menu bar menu does the same. It uses the Accessibility permission to move the window and never reads what's in it. Change or turn off the key in Settings → Tools; a launcher that already used ⌥/ keeps it."
                ),
            ]
        ),
        (
            "Site Configuration",
            [
                (
                    "Why is there no address bar when opening a URL?",
                    "It opens in Chrome's --app mode, which provides a clean web-app experience without browser UI."
                ),
                (
                    "How does \"Reuse Existing Window\" work?",
                    "On the first launch after enabling it, Chap opens a new Chrome --app window and remembers that window ID for this launchable. Later launches bring forward only that Chap-created window and reapply its configured size and position."
                ),
                (
                    "Does reuse select a regular Chrome tab I already opened?",
                    "No. Chap never searches user tabs by URL, window title, or the currently active window. It reuses only the window created by that launchable so another Chrome work window is not moved."
                ),
                (
                    "When is the reused-window link reset?",
                    "It resets when the window closes, Chrome restarts, the configured URL changes, or reuse is disabled. The link lasts only for the current Chap session, so the first launch after restarting Chap creates and links a new window."
                ),
                (
                    "Windows always open in the center. Can I change the position?",
                    "Regular launchables stay centered on the target display."
                ),
                (
                    "How do I open on a specific monitor?",
                    "Choose the desired monitor from the Display list or click it in the Preview map. The Follow Cursor toggle opens on the screen where your cursor is. While Follow Cursor is on, the Display list is disabled; you can still click Preview screens to edit their sizes."
                ),
                (
                    "What if I register the same URL/app twice?",
                    "A duplicate warning appears and it won't be saved."
                ),
            ]
        ),
        (
            "Settings & Saving",
            [
                (
                    "How do I save changes?",
                    "Changes save automatically as you type. Press ⌘S to save immediately."
                ),
                (
                    "How do I quickly add a site?",
                    "Press ⌘N to add a new site with automatic focus on the Name field."
                ),
                (
                    "Where is the config file stored?",
                    "At ~/.chap.json. You can edit it manually; changes take effect after restarting the app."
                ),
                (
                    "I lost my settings. Can I recover them?",
                    "An automatic backup exists at ~/.chap.json.bak. Copy it to ~/.chap.json to restore."
                ),
                (
                    "How do I transfer settings to another computer?",
                    "Use Settings → General → More → Export… to save your Launchers, General, Appearance, Notch, Trackpad, and Tools settings as JSON, then Import it on the other computer. You can also drag and drop a .json file onto Settings. Chap asks before replacing unsaved changes."
                ),
            ]
        ),
        (
            "Display & Resize",
            [
                (
                    "Which screen does it open on with multiple monitors?",
                    "You can assign a display per site. Choose Follow Cursor to open on the screen where your cursor is; press it again to pin the current preview or cursor screen."
                ),
                (
                    "How do Size Presets work?",
                    "Click a window-shape thumbnail under Size Preset (hover to see it in the preview first). The top row is landscape: Compact, Standard, Comfortable, Wide, Workspace, and Max; the bottom row is portrait: Sidebar (chat, notes), Tall, Document (PDFs, docs), and Half (half the width, full height), plus Custom. Choose one to recalculate the size for the screen at launch time. Max fills the full height left by the menu bar and Dock, so there is no gap above or below (width stays at 94%). Editing Width or Height switches the item to Custom and saves that exact size. Focus left the list in 2.19.2; items already set to it keep the same size."
                ),
                (
                    "What size reference does Follow Cursor use on external monitors?",
                    "Follow Cursor opens on the cursor screen, but default preset sizes are calculated from the built-in display first, then fitted to the target screen. While following the cursor, click a monitor in the Preview map to edit and save that monitor's own Size Preset or Custom size without leaving Follow Cursor. In normal mode, clicking the Preview map selects that screen as the site's target display. The preview window shows the current preset or Custom label in its center."
                ),
                (
                    "Which preset is used for new items?",
                    "URL starts with Standard, App starts with Comfortable, and Finder starts with Compact. After you save a different preset, it stays with that item across app restarts."
                ),
                (
                    "What is the Guide Window?",
                    "It shows a translucent outline where the window will appear when launching a site. Toggle it with the \"Guide Window\" switch in Settings → General → Launching."
                ),
                (
                    "What if the window is larger than the monitor?",
                    "It's automatically scaled down to fit within the monitor's visible area."
                ),
            ]
        ),
        (
            "Miscellaneous",
            [
                (
                    "I don't see a Dock icon.",
                    "That's normal. Chap is a menubar-only app and doesn't appear in the Dock."
                ),
                (
                    "Can I change Chap's color?",
                    "Yes. Pick one of seven colors in Settings → Appearance → Accent Color (blue is the default; crimson is a deeper red so it never looks like a warning). Buttons, selections, notch icons, the Keep Awake dial, and the status bar icon use it. With Notch Glow set to Accent, the glow flows in shades of it too. The seal and its water, the app icon, and the Colorful glow keep their own colors."
                ),
                (
                    "How do I completely uninstall?",
                    "In Settings, open General and choose More → Uninstall. This removes the app along with its config files."
                ),
                (
                    "How do I report a bug?",
                    "In Settings, open General and choose More → Report Bug... to open the GitHub issues page."
                ),
                (
                    "The app suddenly stopped responding to shortcuts.",
                    "Restart Chap to register its shortcuts again. If the issue continues, check whether another app registered the same Option combination first."
                ),
            ]
        ),
        (
            "Text Tools",
            [
                (
                    "Can I format JSON or decode Base64 from the notch?",
                    "Place Text Tools in a slot in Settings → Notch → Slots. Paste a time or JSON into its field in the notch (⌘V) and Chap lists conversions; click one to copy it. A time shows in the zones you pick and as Unix seconds (even loosely written, like `2026 1226 05:00`), Unix time becomes a date, and JSON comes out pretty or on one line. Pick time zones in Settings → Tools → Text Tools. It never goes online and keeps nothing."
                )
            ]
        ),
        (
            "Notch Activity",
            [
                (
                    "Something unfolds beside the notch for a moment.",
                    "That's Notch Activity. When you plug in or unplug, when a new screenshot or download lands in a shelf you placed in the notch, or when you change volume or brightness from the trackpad edge, the notch unfolds for a moment to show it, then tucks away. Click a screenshot or download to see it in Finder. It doesn't appear while the dock is open or on a screen without a notch. No permission is needed; turn each kind off in Settings → Notch → Notch Activity."
                ),
                (
                    "There's a bolt and a time left of the notch.",
                    "Keep Awake is on, and the number is the time left (3h, 45m). If a timer is running, its time shows there instead. Point at it to open the dock."
                ),
            ]
        ),
        (
            "Trackpad",
            [
                (
                    "How do I change volume or brightness from the trackpad edge?",
                    "In Settings → Trackpad, set Edge Controls to Always (it starts Off). Choose Hold ⌥ instead and it works only while you hold ⌥ Option as you slide in, so it almost never changes by accident. Slide a finger from the laptop body onto the left or right edge of the trackpad, then move straight up or down. By default the left edge is brightness and the right is volume; up raises, down lowers. The pointer holds still while you slide, and a level bar shows under the notch."
                ),
                (
                    "What if my palm brushes it while typing?",
                    "Touches that start in the middle, two-finger touches, and touches right after a key press are ignored. If it still moves by mistake, set Touch Guard to Strong (the touch has to land closer to the edge, and Chap waits longer after typing), or set Edge Controls to Hold ⌥."
                ),
                (
                    "Does it need a permission?",
                    "No. Chap reads finger positions only and keeps nothing; for the keyboard it only checks how long ago a key was pressed. Apple doesn't publish a way to read the trackpad, so a future macOS may stop it working. If that happens, Settings → Trackpad says it isn't available on this Mac and everything else keeps working."
                ),
            ]
        ),
        (
            "Notch Launcher & Chap Drop",
            [
                (
                    "How do I open the Notch Launcher?",
                    "It is always on, so there is nothing to turn on. Hover the notch to open it. On a Mac without a notch, point at the top middle of the menu bar and the same dock opens (nothing is drawn there until you do, so the menu bar stays clear). Set up slots and strip icons in Settings → Notch, and the look and glow in Settings → Appearance. The classic status menu and Option shortcuts keep working too."
                ),
                (
                    "Who is the seal on the left of the notch?",
                    "That's Chap. The baby seal is Chap itself, the same drawing as the app icon. It rests on the left of the notch's black strip, flicks its tail when you open the notch (it stays still with Reduce Motion on), and when Keep Awake starts it hops, splashes into the water, and pops back up, then wags its tail while Keep Awake runs. When you check off a to-do it flicks its tail once. It is just decoration, so clicking it does nothing."
                ),
                (
                    "Can I collapse the Screenshots or Downloads slot?",
                    "Yes. Hover the slot and a collapse button appears at the end of its title (or right-click the title and choose Collapse). The slot folds into a small white icon on the left of the notch's black strip, across from Drop, Mirror, and Quick Note on the right. With no screenshots, the Screenshots slot stays folded on its own until you take one. The dock narrows to fit the remaining slots; click the icon to expand the slot again. A folded slot opens by itself when you open the notch within 10 minutes of a new screenshot or download (your setting stays; fold it again and it waits for the next file)."
                ),
                (
                    "How does the To-do slot work?",
                    "Place To-do in slot 3–6 in Settings → Notch. Click Add (when the list is empty, the Add to-do button or anywhere in the slot), type, and press Enter; the next line is ready right away. Click a circle to check an item off (it stays in place); double-click a title to edit it. Hover a row and click × at its right end (or right-click) to delete. When something is done, a small Clear appears by the title while you hover the slot (or right-click the title and choose Clear Completed); if only some items were cleared, Undo brings them back for a few seconds. When everything is done the slot says \"All done.\" with Back to see the list again and Clear to empty it. It holds up to four items so the list fits at a glance; clear finished ones to make room. It stays on this Mac (no permissions, no sync)."
                ),
                (
                    "What is the CPU, memory, and storage line under the dock?",
                    "A thin line at the bottom of the dock shows CPU, memory, and startup disk usage, plus memory in use and free space, such as \"9.8 of 16 GB · 312 GB free\". A bar turns orange above 85%, and in a narrow dock the text goes first so it stays on one line. Only while the notch is open, Chap reads CPU and memory every 2 seconds and storage every 30, with public macOS APIs, and stops when it closes. No permission is needed and nothing is recorded. Click Storage to open Storage in System Settings and free up space with the macOS recommendations (Chap never deletes files). It takes no slot; turn it off in Settings → Notch → CPU, Memory & Storage."
                ),
                (
                    "The seal in the menu bar is wagging its tail.",
                    "That's Wag With CPU. Like RunCat, Chap wags faster the busier your Mac is, and rests below 10% CPU. It checks only CPU, every 2 seconds, needs no permission, and records nothing. It moves slowly when your Mac is quiet and fastest only when it's very busy (75% and up). With the seal icon picked, turn it on or off in Settings → Tools → Menu Bar."
                ),
                (
                    "When does Quick Note save?",
                    "It saves as you type, and right away when you click anywhere outside the note or switch apps. The bottom-right corner shows the last save, such as \"Saved · 6:12 PM\" (with the date if it was not today). Clicking the note icon or pressing ⌥N opens the note window attached just below the notch (change or turn off the shortcut in Settings → Tools). Drag it anywhere after that. Press Esc to close it; whatever you typed is saved first. The note has seven pages: click a rainbow dot at the top or press ⌘1–⌘7 to keep things apart, and Chap reopens the last page you used. A solid dot means its page has text; an empty page shows just an outline."
                ),
                (
                    "I deleted my Quick Note by accident.",
                    "Before overwriting the note, Chap keeps the previous version (at most every 10 minutes, and right away when a long note loses more than half its text). Click the clock icon (Show Backups) in the note window's toolbar to open the backup folder; the newest ten of each page are kept, named by time (page 2 starts with QuickNote 2-). If the note file ever can't be read, Chap moves it to the same folder instead of overwriting it with an empty note."
                ),
                (
                    "What do the number and letter keycaps in the notch mean?",
                    "They are Option shortcuts. The notch shows just the key for readability: a keycap that reads 1 means ⌥1. Hover over it to see the full combination."
                ),
                (
                    "How does the timer work?",
                    "Pick a length from Timer in the status menu, or open the notch Keep Awake slot and click the timer icon in its title row (or swipe with two fingers on the trackpad). Drag the dial to choose 5 minutes to 1 hour, then click Start in the center. While it runs and the notch is closed, the time left shows beside the notch; when it ends, Chap plays a sound and shows Time's up. One timer runs at a time, it ends when you quit Chap, and it doesn't keep your Mac awake (Keep Awake does that)."
                ),
                (
                    "How do I arrange the notch slots?",
                    "Settings → Notch → Slots has six slots. The first two are fixed to Screenshots (slot 1) and Downloads (slot 2); you can't move them, only click to turn each on or off (a folded shelf becomes an icon left of the notch, so its slot stays on the left). The other four take four of Launchers, Apps, Keep Awake (switches between keeping the screen awake and a Timer on one dial), To-do, and System. With five widgets, the one left over waits in the Add row; drag it onto a slot to swap it in. Launchers holds the Sites and Finder lists (Apps is a grid of app icons); switch with the icons in its title, a click on the empty part of the title row, or a two-finger swipe on the trackpad (Chap remembers the last one). The current tab's name doesn't open anything; point at it and click the › beside it to open its settings. Older Sites, Finder, and Workspaces slots become Launchers and Apps in place. Drag widgets in, or use a slot's context menu or VoiceOver actions."
                ),
                (
                    "What is the difference between Custom and Glass?",
                    "Custom provides color and opacity on macOS 14 or later. Glass uses Apple Liquid Glass on macOS 26 or later. Pick the appearance (System, Light, or Dark); System follows the macOS appearance. The glass always uses the Regular material so text stays legible over any background."
                ),
                (
                    "Why does the notch glow?",
                    "That's Notch Glow. The notch glows once when Keep Awake or a timer starts or ends, a little brighter and longer when a timer finishes. It doesn't stay lit. Under Also Glow When, it can also light up once when a new screenshot or download lands in a shelf on the notch (New Files) or a launcher puts a window in place (Windows), and the dock glows while you drag files onto it. Turn it off with the switch in Settings → Appearance → Notch Glow, and pick Colorful or Accent under Glow Color. It doesn't show when Reduce Motion is on."
                ),
                (
                    "How does Chap Drop work?",
                    "Drag files toward the notch or its right Drop badge. The main dock shows a translucent Drop here layer and Chap remembers the original files instead of copying them: it follows a moved or renamed file, and a deleted original on a connected drive leaves Chap Drop too. Eject an external drive and Chap keeps those references hidden until the drive returns. Only items from temporary locations, such as an image dragged from a browser, are copied into ~/Library/Application Support/Chap/Drop/. Removing an item never deletes the original. Open, drag out, or remove them from the bottom file row."
                ),
                (
                    "Does the Screenshots widget move my files?",
                    "No. It only reads up to twelve of the newest images (four at a time; scroll for the rest) from the current macOS screenshot folder. It does not move or duplicate the originals. Click the Screenshots title to open that folder in Finder at Standard size, centered on screen (the Downloads title works the same way). The folder is shown in Settings → Notch → Screenshot Folder; Change… opens the macOS Screenshot app, where Options → Other Location… lets you pick or create a folder, and Chap follows along. If screenshots go to the Desktop, other images there show up too, so a folder of their own works best."
                ),
                (
                    "How many URL, App, or Finder launchables can I add?",
                    "URL and Finder allow four each, and App allows six because the notch shows apps as an icon grid of two rows (two columns for up to four, three for five or six). The limits keep the status menu and each notch slot short and predictable, and each type is counted separately."
                ),
            ]
        ),
        (
            "Keep Awake & Menu",
            [
                (
                    "How do I use Keep Awake?",
                    "Click the menubar icon → Keep Awake, then choose 30 minutes, 1, 4, 8, or 12 hours. It only prevents the display from sleeping; it does not block system sleep or log you out."
                ),
                (
                    "How do I turn a session off early?",
                    "Open Keep Awake again; it shows the remaining time along with a Turn Off item. Clicking it releases the session immediately."
                ),
                (
                    "How does the notch Keep Awake dial work?",
                    "Place Keep Awake in slot 3–6 in Settings → Notch. Drag the arc to pick 1 to 12 hours (Chap remembers your last setting) and click the center to start. While it runs, the arc winds down with the time left; click the center again to stop. It is the same session as Keep Awake in the menu."
                ),
                (
                    "What happens to a session if I quit or restart Chap?",
                    "Chap always asks for confirmation before quitting, with Cancel as the default. Choosing Quit exits Chap and releases any active Keep Awake session. Keep Awake starts off next time."
                ),
                (
                    "What is the seal that briefly appears in the middle of the screen?",
                    "It's a short overlay shown whenever a session starts or ends (manually or by expiring). Chap is awake with its tail up when a session starts and asleep with a z when it ends, along with a subtle sound. It appears in the middle of the built-in display with the notch, and nowhere else. While active, Chap also turns the status bar icon your accent color (Settings → Appearance → Accent Color)."
                ),
                (
                    "Can I cover my screens while I step away?",
                    "Press ⌥L, click the menubar icon → Cover Screens, or click the moon icon at the right end of the notch strip, and every connected screen goes black. Tap ⌥ Option by itself to come back; forgot? Press any key 10 times quickly. Change or turn off ⌥L, and set a line to show under the clock (\"Back in 10 minutes\"), in Settings → Tools → Cover Screens. With more than one screen, the clock stays on the MacBook's display and Chap flicks its tail now and then on the others, drifting slowly around the screen like a screensaver (it stays put with Reduce Motion on). While the cover is up the display stays awake on its own, so you do not need Keep Awake, and the cover stays even after a Keep Awake session ends. When you come back, \"Welcome back\" shows for a moment in the middle of the screen."
                ),
                (
                    "Does Cover Screens lock my Mac?",
                    "No. It is a cover, not a lock: it asks for no password, quitting Chap lifts it, and screen sharing or recording simply captures the black cover. For a real lock, use macOS Lock Screen (⌃⌘Q)."
                ),
                (
                    "How do I shorten the menu's site list?",
                    "In Settings → Tools → Menu Bar, uncheck URL, App, or Finder under Menu Sections to hide that launch type's section from the menu."
                ),
                (
                    "If I hide a section, do those sites lose their shortcuts too?",
                    "No. Hidden sections still launch with their configured ⌥ shortcuts; they're only removed from the menu list."
                ),
            ]
        ),
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Language toggle header
            HStack {
                Spacer()
                Button(action: { isEnglish.toggle() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "globe")
                            .font(.system(size: 12))
                        Text(isEnglish ? "한국어" : "English")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(DS.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(DS.accentSoft)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, DS.padding)
            .padding(.top, DS.paddingSmall)

            ScrollView {
                VStack(alignment: .leading, spacing: DS.spacing) {
                    ForEach(sections.indices, id: \.self) { sIdx in
                        let section = sections[sIdx]
                        CardSection {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(section.0)
                                    .font(DS.headlineFont)
                                    .foregroundColor(DS.textPrimary)
                                ForEach(section.1.indices, id: \.self) { qIdx in
                                    let qa = section.1[qIdx]
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Q. \(qa.0)")
                                            .font(DS.bodyFont.weight(.medium))
                                            .foregroundColor(DS.textPrimary)
                                        Text("A. \(qa.1)")
                                            .font(DS.bodyFont)
                                            .foregroundColor(DS.textSecondary)
                                    }
                                    if qIdx < section.1.count - 1 {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(DS.padding)
                .textSelection(.enabled)
            }
        }
        .frame(minWidth: 1000, minHeight: 500)
        .background(DS.surfaceBg)
    }
}
