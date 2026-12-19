# 윤회수선전 한국어 패치 v1.1.2

- 패키징 기준: 기반 v1.1.1 ZIP의 strings 3종과 기존 31종 PNG를 계승하고 천부 아이콘 7종을 신규 추가한 38종 `textures/`, `fonts/` 2종, `json/` 18종, `strings/` 3종을 한 폴더에 구성한다. `ReXiuxianKoreanPatch.dll`은 구 v1.1.1 릴리스 DLL을 병합하지 않고 `Plugin.cs`(1.1.2)·`AssemblyInfo.cs`에서 신규 빌드한 v1.1.2 DLL을 사용한다. (이 작업본에는 fonts·json·DLL 바이너리가 커밋되지 않으므로 릴리스 ZIP은 위 소스와 에셋으로 새로 패키징해야 하며, 구 v1.1.1 DLL 병합은 금지.)
- 천부 아이콘 7종(`talent_01`·`talent_02`·`talent_03`·`talent_04`·`talent_05`·`talent_07`·`talent_17`, 각 89×88 RGBA)을 `ReXiuxianKoreanPatch/textures/`에 배치, 원본 대비 SHA-256 7/7 일치. `textures/manifest.json`에 7건 등록(기존 31종 유지 → 총 38종, 키·파일명 중복 0).
- v1.1.2 릴리스 ZIP `ReXiuxianKoreanPatch_v1.1.2.zip` 빌드: v1.1.1 ZIP의 정적 자산(fonts 3종, json 18종) + 저장소의 strings 3종·textures 38 PNG·`manifest.json` + 신규 빌드 DLL(1.1.2.0) + `install.cmd`/`uninstall.cmd`/`README.md`, 총 67파일. 구 v1.1.1 DLL 미사용(해시 상이). `unzip -t` CRC PASS. v1.1.1 릴리스 ZIP에는 BepInEx 런타임이 포함되지 않으며(게임 내장 런타임 사용), `install.cmd`도 런타임 파일을 요구하지 않는다.
- Assembly-CSharp.dll에서 Cecil로 중첩 타입 포함 CJK ldstr 935개 고유값 추출. Plugin.cs의 TranslateText와 TranslateCore로 번역 전후 동일한 문자열 560개(서식 189)→552개(183). 일반 로그·테스트·내부 정보 등 552개는 추가하지 않음. 보강한 8개는 연도 건너뛰기, 보상, 결산 2개, 윤회 횟수, 용량, 사건 패널 2개. 일부는 기존 숫자 치환 후에도 번역되므로 화면 누락 8건이라는 의미는 아님. GameEventPanelController.Update→SetGameEventInfoTxt→TMP_Text.set_text, 활성 프리팹 확인.
- exact 376, patterns 53, inline 114. 전역 `inline.json`의 `[无]` 치환을 제거해 입력 필드 `A[无]B` 변형을 막고, `[无]`는 `exact.json` 전용과 사건 상태 패널 문맥 패턴 2종(`[无]`/숫자 이벤트 id)으로만 한정. .NET Regex 53/53 컴파일, 전체 exact 파이프라인 374(ZWS 2건 제외) 및 표본·표시 10+입력 5(비변형)+사건 패널 3+DLL 버전 2 통과, 잔존 한자 0. Release 빌드 0경고/0오류. 버전은 `Plugin.cs:38`·`README.md`·`install.cmd`·`HANDOFF.md` 모두 `1.1.2`로 정렬(기존 README 1.1.1 vs Plugin.cs 1.0.0 불일치 해소), DLL `FileVersionInfo` 1.1.2.0 확인용 `AssemblyInfo.cs` 추가. `.cmd` CRLF 파일의 `git diff --check` 오탐은 `.gitattributes`(`*.cmd text eol=crlf whitespace=cr-at-eol`)로 해소.
- 설치·제거 오류 분기 3+2개 정적 확인. Windows PowerShell 스테이지 검증은 교체 전에 DLL을 `[System.Reflection.AssemblyName]::GetAssemblyName`으로 관리 어셈블리 이름(`ReXiuxianKoreanPatch`)·정확한 버전(`1.1.2.0`)만 일치 허용(구 1.1.1.0·1.1.20.0·타 어셈블리명·비관리/절단 파일 거부, 느슨한 UTF-16 바이트 검색 제거), 모든 JSON은 `ConvertFrom-Json` 전 원문 토크나이저로 오브젝트 키 중복(중첩·이스케이프 동치 포함)을 거부, 천부 아이콘 7종 존재, `manifest.json` 38종·키/파일명 중복 0·`talent_01`·`02`·`03`·`04`·`05`·`07`·`17` 매핑 및 모든 PNG 존재, fonts 2종, strings 3종, json 18종을 확인. 이전 플러그인은 BepInEx/ReXiuxian-install-*/previous에 보존. 설치 실패 시 복원 오류 메시지 확인.
- 기준 커밋 `338668eb8e273f94533fec49337e2277cca5bc4d`. `SHA256SUMS.txt`는 v1.1.2 패키지 기준으로 갱신.
- 검증: manifest JSON 유효(38 엔트리 전수 존재, 38 PNG 헤더/zlib/PIL 디코드 OK), 7종 아이콘 원본 SHA-256 일치, 기존 31종 PNG v1.1.1 원본 SHA-256 일치, JSON/정규식 53/53, .NET 테스트 PASS(`A[无]B` 비변형·사건 패널 `[없음]`·잔존 한자 0), `install.cmd`/`uninstall.cmd` 정적 구문 점검, `git diff --check` PASS. `install.cmd`의 PowerShell 블록 원문을 그대로 추출해 PowerShell 7.4.6(.NET 8)에서 실제 빌드 v1.1.2 DLL·실제 payload로 실행 18/18 PASS(정상 1, DLL 1.1.1.0·1.1.20.0·타 이름·텍스트·랜덤·절단 6 거부, manifest 원문 중복 키·문자열/JSON 중복 키·중첩·이스케이프 동치·이스케이프 따옴표 키 5 거부, 기존 38종·7종 매핑·파일 존재·fonts/strings/json 회귀 6), 중복 키 토크나이저 단위 15/15 PASS. 어셈블리 이름·버전 비교를 `[string]::Equals(..., [StringComparison]::Ordinal)`로 강화해 소문자 `rexiuxiankoreanpatch` 1.1.2.0 거부 회귀 PASS(pwsh 7.4.6, 정상 대소문자 1.1.2.0 통과·소문자 변형 거부).
- 최종 ZIP 검증: `$TMPDIR`에 최종 ZIP을 풀어 `install.cmd` PowerShell 검증 블록 원문(31~46행)을 pwsh 7.4.6으로 실행해 신규 1.1.2.0 DLL·38 PNG·18 JSON·fonts 2종·strings 3종·manifest 38종 실페이로드 PASS(exit 0). Linux 경로 구분자(`\`) 호환을 위해 추출 페이로드에 역슬래시 별칭 symlink를 추가했고 파일 내용은 ZIP 원본과 동일. 구 v1.1.1 DLL(AssemblyVersion 0.0.0.0) 교체 시 identity mismatch로 거부(exit 1) 확인. 18 JSON·3 strings·manifest 중복 키 0, 38 PNG/manifest 전수 존재.
- 2026-12-20 RTX 5090 Windows Steam 실측: 원본 게임 폴더를 별도 보존한 뒤 동일 경로의 SHA-256 일치 복제본에서 ZIP의 install.cmd 및 uninstall.cmd를 cmd.exe로 실행(각 exit 0). Windows PowerShell 5.1.26100.10248에서 AssemblyName.GetAssemblyName Ordinal 검사(ReXiuxianKoreanPatch 1.1.2.0), 매니페스트 38종·중복 키 검사 통과. Re-xiuxian Legend Korean Patch 1.1.2, JSON=18, Exact=376, Patterns=53, Inline=114, Textures=38, Fonts=OK. 한국어 타이틀·새 윤회·운명 천부 메뉴 캡처 확인.
- BepInEx 오류·예외 0건. 정상 종료·제거 후 대상 플러그인 디렉터리 부재 확인. 기존 한패·모드 포함 원본 폴더 복귀, 게임·세이브 전체 상대경로와 파일별 SHA-256 전후 일치.
- SHA-256 (게임 목록 / 세이브 목록 / 화면 / BepInEx 로그):
  - cb9209a18fe4e385d0148aa70b3a7d39fc727af8b20bbc6727a24e2a2801e44b
  - 0ad909ab4d4615b12ee7838eee713e668a2d2bf377707431057202091f16dde1
  - e6c4bc5024df03dcda5781c620313202113e48d18ec2868d8e6553df24c7beca
  - ce62e7e1fa67a8019d28cb535f1356f50041bdefb603e2bc2d10aac1f0b7fd71
- NOT_RUN: Windows 실패 주입, 세이브 로드·저장 및 전체 플레이.

## SHA-256 (기반 ZIP·검증 DLL·변경 파일)

```
d253164b05cd166ba62bf424f7e2efd94453a01bdd320c69dcf541c5b042624e ReXiuxianKoreanPatch_v1.1.1.zip (기반)
5c320f2d5089cced2a372c3188071289d6d49444b53ab8831c3a1cc6362ae333 ReXiuxianKoreanPatch_v1.1.2.zip (v1.1.2 패키지)
b46f7f57b0d93a63662e32a32ba781c2c1de57c3715022316946837de0aacc41 ReXiuxianKoreanPatch.dll (v1.1.2 빌드)
894e76b08424be16b283980abe2a9bb7860946c3d7f5e038ca432bda091ae48c exact.json
1aeca6a8c08dae5970700e27ceab9102373168cda2369d61527df45725c27740 inline.json
8235b45cb30d63158bd5eacdb2518eb0d32166f72b0f38408e03743c39a884cc patterns.json
23ac559349b6416924c1b1506922eb10262c6b7e033bc01fa16ff755eee8cf4e manifest.json (38종)
7c4956e5b7fbb749ebbdfb48f68bf26f2a82ad93df463f6ec373c6d53a894f25 Plugin.cs
55ee6a9e143cfce4a3ed8ddc6a901198c5fa99d396847c4208432a63289727e2 AssemblyInfo.cs
8e12f776af1e37eabe6860416887966597ea7a06daa9a3a67fd7c62c6656e049 README.md
265dd0339dfbd3408e8e0ff55a7ddd5fd7c85b9bf46b8e08313efd75a2fd48f2 install.cmd
3cdd3331e0a6c2061710c5de705eb81bb0e35f8e84b22ebff950ebe60b83f96d .gitattributes
5bbb1fbf34987626aa5713f8ef16bed8b5077a68e840bc17a1bb1097915330fa talent_01.png
dbf353e779d6eb558775987f9deb1628b9b736f31368b5e1e244c18877fd1a6b talent_02.png
a05943ab86bbdec0e955b8700dad84d015931e87f03a0c2148d7a20a993aee64 talent_03.png
665ad683c14f99ab6410f385d474f7cdab4a8c55890364c8e780eafd09d4868d talent_04.png
bb5de2c5f80b6b5b99b3b915adb63fd6426cb064a5586ce50fb1a0904c5667d8 talent_05.png
fa224d96c15602ac9b777db3d3bd8e6157b251323554d292a738de1bcf06ac29 talent_07.png
398412bafe682d01e54174617f62025754af2913f59ed55fbb6c26d946636f63 talent_17.png
```
