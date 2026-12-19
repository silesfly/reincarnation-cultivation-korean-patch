# 윤회수선전 (轮回修仙录 / Re-xiuxian Legend) 한국어 패치 v1.1.2

Steam 정식판 **《윤회수선전 (AppID 3458620, Build 21565338)》**용 무수정 BepInEx 5 한국어 패치입니다.
게임 원본 파일을 일절 덮어쓰지 않으며, 내장 BepInEx 5 + NextFramework 및 스팀 창작마당 모드와 호환됩니다.

## 수록 내역
- **JSON 게임 데이터 테이블 18종 (5,796필드)**: 사건·대화·선택지·법술·도구·장비·연단·제련·경지·천부·적·상점·업적·엔딩 전수 원문 재번역 및 2단계 퇴고 완료 (잔존 한자 0건, 무협/선협 용어 통일)
- **v1.1.1 고유명사 한자음 음차 전수 감사**: 법술·인명·종문·영보·단약·지명 고유명사 **469건** 전수 검수 및 풀어쓰기 교정(JSON 18종 179필드 한자음 음차 표준화, 현대 패러디·일반 명사 자연어 유지)
- **UI 프리팹·C# 런타임 문자열 (정확 376 / 정규식 53 / 인라인 114)**: 타이틀·설정·운명 천부·반생 천부·전투 로그·툴팁·결산·기본 이름(`장불범`) 전면 대응 및 버튼/HUD 줄바꿈 교정
- **한국어 UI 텍스처 38종**: 타이틀 로고(`윤회수선전`), 붓글씨 헤더(`운명 천부`·`지난 생의 꿈`·`엔딩과 업적`), 버튼(`설정`·`법술`·`가방`), 반생 천부 배너 5종, 오행 영근 12종, 경지 배지 7종, 천부 아이콘 7종(`talent_01`·`02`·`03`·`04`·`05`·`07`·`17`)
- **한국어 폰트 (SIL OFL 1.1)**: `NotoSansKR-Medium.ttf` + `SongMyung-Regular.ttf` (TextMeshPro 동적 SDF 폴백) 및 Windows 동적 OS 폰트(레거시 UGUI 대화창)

## 설치 방법
1. `ReXiuxianKoreanPatch_v1.1.2.zip` 압축을 풉니다.
2. `install.cmd`를 실행하거나, `ReXiuxianKoreanPatch` 폴더 전체를 아래 경로에 복사합니다.
   `Steam\steamapps\common\轮回修仙录\BepInEx\plugins\ReXiuxianKoreanPatch`
3. Steam에서 게임을 실행합니다.

## 제거 방법
- `uninstall.cmd`를 실행하거나 `BepInEx\plugins\ReXiuxianKoreanPatch` 폴더만 삭제하면 즉시 원복됩니다. (세이브 파일 무손상)

## 저작권 및 라이선스
- 본 배포물에는 원작 게임의 바이너리·에셋 파일이 포함되지 않습니다.
- 동봉 폰트(`NotoSansKR-Medium.ttf`, `SongMyung-Regular.ttf`)는 SIL Open Font License 1.1(`fonts/OFL.txt`)을 따릅니다.
