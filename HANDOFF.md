# 윤회수선전 한국어 패치 v1.1.3 — 릴리스 노트 동작 설명 정정(2026-12-25)

- 기준 `feat/installer-prep` `218fd8d`. 코드·ZIP·README는 바꾸지 않고 `RELEASE_NOTES_v1.1.3.md`와 이 문서만 고쳤다. 커밋 뒤 `release/v1.1.3`을 `origin/main`(`1c8fd64`) 위 1커밋으로 다시 만들고 `feat/installer-prep`과 트리가 같은지 `git rev-parse`로 확인했다. push·태그·릴리스·병합은 하지 않았다.
- **`RELEASE_NOTES_v1.1.3.md` 정정(코드 직접 확인)**:
  - 중단 뒤 다음 설치 복구: `install-stage.ps1:209-220`은 남은 백업 폴더가 이 패치의 것인지(`Test-OwnerBackupDir`) 먼저 확인해 아니면 설치를 멈추고, 패치 폴더가 없을 때만 `previous`를 제자리로 되돌린 뒤 백업 폴더를 지운다. 패치 폴더가 이미 있으면 사본만 지우고 새로 설치한다. '남은 사본을 먼저 되돌립니다'를 이 순서와 조건·중단 동작으로 고쳤다.
  - 제거 범위: `uninstall-stage.ps1`과 `uninstall.cmd:18-21`에서 패치 폴더(`BepInEx\plugins\ReXiuxianKoreanPatch`)와 전용 설정 파일(`BepInEx\config\com.hyupwiki.rexiuxian.koreanpatch.cfg`)은 정해진 경로 그대로 지우며 안의 DLL을 확인하지 않는다. 백업 폴더(`BepInEx\ReXiuxian-backup`)는 `state.txt` 표시 파일이나 `previous` 안 DLL의 어셈블리 이름으로 확인되거나 비어 있을 때만, 옛 설치기의 임시 폴더(`BepInEx\ReXiuxian-install-*`)는 안 DLL로 확인될 때만 지우며 확인되지 않은 백업·임시 폴더는 남긴다. 옛 판을 되살리지 않고 다른 모드·게임 원래 BepInEx 파일은 건드리지 않는다. 대상별로 조건을 나눠 적었다.
  - 게임 업데이트 병합: `JsonMerge.cs:160-225`는 행 ID가 아니라 `props` 속성 이름과 원문 64비트 SHA-256으로 판정한다. 새 항목이라도 번역 대상 속성에 기존과 같은 문장이 있으면 번역되고, 새 문장·바뀐 원문·번역 대상이 아닌 필드는 게임 원문을 유지한다. 전체 파일 원본 SHA-256·길이가 같을 때만 한국어 테이블을 그대로 적용한다(빠른 경로). 이에 맞춰 문장을 고쳤다.
  - 같은 이해를 부르는 다른 줄은 없었다. `README.md:24`의 '설치 도중 꺼졌다면 다음 설치가 그 백업을 먼저 되돌린 뒤 새로 설치합니다'가 같은 줄임 표현이며 README는 배포 ZIP에 들어 있으므로 고치지 않고 **다음 판에서 문구 보완**한다. 같은 README:23·25의 제거 조건 표현도 함께 다듬을 후보로 둔다.
- **문서-코드 충돌**: 릴리스 노트 3문장 vs `install-stage.ps1`·`uninstall-stage.ps1`·`uninstall.cmd:18-21`·`JsonMerge.cs` → **RESOLVED**(이번 정정). README:24처럼 배포 ZIP에 든 문구는 **PENDING**(다음 판 문구 보완, 이번 범위에서 의도적 미수정). 그 밖의 새 불일치 없음.
- **배포 사본**: `.local/release-v1.1.3/RELEASE_NOTES_v1.1.3.md`를 갱신해 작업 트리 릴리스 노트와 SHA-256 `498dc30ce6eab4c82bf0faeb3eb664e73e3dc808af1f870850c5112c9e636455`이 같다(이전 절의 `dba48617…` 대체). ZIP은 바꾸지 않았고 `dist/`·`.local/release-v1.1.3/` 사본 모두 SHA-256 `03611d8427f9f3f84747d0fbf633b0c06da820dbd890844ab3e409562ec71f6e` 그대로다.
- **개인 정보 검사**: `origin/main..release/v1.1.3` 추가 줄·커밋 메시지에서 개인 계정 경로·사용자 이름·홈 디렉터리 경로·Windows 사용자 폴더 경로·내부 호스트 이름·작업 실행 번호 문자열 0건.
- **NOT_RUN**: 맥북에서 빌드·시험 실행 없음. 코드·ZIP·README 변경 없음. push·태그·릴리스·병합 없음.

# 윤회수선전 한국어 패치 v1.1.3 — 릴리스 노트 문장·숫자 정정(2026-12-25)

- 기준 `feat/installer-prep` `4f67674`. 코드와 ZIP은 바꾸지 않고 `RELEASE_NOTES_v1.1.3.md`와 이 문서만 고쳤다. `release/v1.1.3`을 `origin/main`(`1c8fd64`) 위 1커밋으로 다시 만들고 `feat/installer-prep`과 트리가 같은지 확인했다. push·태그·릴리스·병합은 하지 않았다.
- **`RELEASE_NOTES_v1.1.3.md` 정정**:
  - '제거가 exit 0(259개 항목 삭제)' → 259는 제거 뒤 **남은** 파일 수다(`removed.sha256` 259행). 제거 스크립트는 exit 0으로 끝났고, 남은 259개는 게임 원본·기존 BepInEx 파일이며 이 패치의 파일은 0개다. `unexpected.sha256`(381행)과 대조하면 지워진 122개는 이 패치의 플러그인 폴더 64개·전용 설정 1개·옛 설치 임시 백업 57개뿐이고 게임 원래 파일·다른 모드는 그대로다(로그·캐시 3개만 실행으로 해시 변동). 근거: 두 목록 직접 대조, `newuninstall.log`, `oldinstall.log`의 `ReXiuxian-install-5240-27699\previous` 경로와 57개 해시가 원래 플러그인 폴더와 일치, 플러그인 64개 해시가 공개 v1.1.2 ZIP과 일치, `v113/verification.md`의 `pre→removed 381→259` 기록.
  - 寒玉(9021011) 내부 경위 문장은 v1.1.2 사용자에게 달라진 점이 없어 릴리스 노트에서 뺐다(이 문서의 선택지 번역 정정 절에는 남김).
  - 나머지 숫자 대조: v1.1.2 ZIP 67파일·v1.1.3 ZIP 70파일(5,021,631 B, SHA-256 `03611d84…`), 항목별 대조 추가 3(`merge/index.json`, `install-stage.ps1`, `uninstall-stage.ps1`)·변경 5(`README.md`, `install.cmd`, `uninstall.cmd`, DLL, `EventInfo.json`)·동일 62·삭제 0, 설치 65/65는 ZIP 플러그인 파일 65개와 일치, 선택지 목록이 가리키는 `EventInfo.Name` 536개, 모두 근거와 일치해 그대로 두었다. 선택지 번역 정정 7건 표는 v1.1.2·v1.1.3 ZIP의 `EventInfo.json` 값과 7건 모두 일치.
- **문서-코드 충돌**: 공개용 릴리스 노트의 '제거가 exit 0(259개 항목 삭제)' vs `removed.sha256` 259행이 제거 뒤 남은 목록이고 `uninstall-stage.ps1`은 아무것도 되돌리지 않는다는 코드·실기 기록 → **RESOLVED**(이번 절과 릴리스 노트 정정). 寒玉(9021011) 문구는 내부 경위라 공개 문서에서 제거 → **RESOLVED**. 그 밖의 새 불일치 없음.
- **배포 사본**: `.local/release-v1.1.3/RELEASE_NOTES_v1.1.3.md`를 갱신해 작업 트리의 릴리스 노트와 SHA-256 `dba48617753555dbfc238ad3b994bdff48a63a3d6a0356366fac54b4215db345`이 같다(이전 절의 `a1840a40…` 대체). ZIP은 바꾸지 않았고 `dist/`와 `.local/release-v1.1.3/` 사본 모두 SHA-256 `03611d8427f9f3f84747d0fbf633b0c06da820dbd890844ab3e409562ec71f6e` 그대로다.
- **개인 정보 검사**: `origin/main..release/v1.1.3` 추가 줄·커밋 메시지에서 개인 계정 경로·사용자 이름·홈 디렉터리 경로·Windows 사용자 폴더 경로·내부 호스트 이름·작업 실행 번호 문자열 0건.
- **NOT_RUN**: 맥북에서 빌드·시험 실행 없음. 코드·ZIP 변경 없음. push·태그·릴리스·병합 없음.

# 윤회수선전 한국어 패치 v1.1.3 — 선택지 버튼 글자 넘침 2차 수정·선택지 번역 정정(2026-12-25)

- 기준 `feat/installer-prep` `684839c` 위의 로컬 작업(`e1162cc` 후속). push·태그·게시·병합하지 않았다. 시작 시 작업 트리에 커밋하지 않은 변경은 없었다.
- **선택지 버튼 구조 확인**: 게임 프리팹(StreamingAssets/ui 번들)에서 `GameEventChoice`·`btn_Choice`·`txt_ChoiceDec`에는 `ContentSizeFitter`·`LayoutGroup`이 없고, `btn_Choice` RectTransform은 255.576×88.705 고정이며 `txt_ChoiceDec`는 양쪽 stretch에 sizeDelta(-20, -6.0641)로 고정 폭 235.576이다. 같은 프리팹의 `NeedAir` VerticalLayoutGroup은 조건 안내 자식만 다루므로 버튼 폭은 글자 길이에 따라 늘지 않는다. 게임 코드 `GameEventChoiceEntity.SetChoiceDecText(gameEvent.info.name)`가 `GameEventChoice/btn_Choice/txt_ChoiceDec`의 레거시 `UnityEngine.UI.Text`에 `EventInfo.Name`을 넣는다. 같은 프리팹의 `txt_NeedItemDec`/`txt_NeedAttrDec`는 `EventInfo.Desc` 조건 안내 문구이며 이번에 건드리지 않았다. 선택지 버튼 글자는 `EventInfo`의 `Name` 필드다.
- **글자 폭 실측·넘침 개수**: `girl.png`(1280×720)에서 버튼 글자는 Malgun Gothic 24px(프리팹 폰트 36 × 캔버스 배율 1280/1920)와 일치했고(화면 실측 `촌패를` 69px·`응징하다` 93px·`그녀를 데리고` 149px·`도망친다` 94px·`말이 되네` 98px), 프리팹 `btn_Choice` 255.576×88.705에서 여백을 뺀 `txt_ChoiceDec` 폭 235.576(1280×720에서 157.05px)이 한 줄에 들어가는 폭이다. `Choice` 목록이 가리키는 `EventInfo.Name` 536개 중 원래 크기 36에서는 229개가 한 줄 폭을 넘는다(가장 긴 문구는 24px 화면 기준 416px). 같은 글꼴(Malgun Gothic) 13px로 536개를 재면 넘는 이름은 0개이고, 가장 긴 `그녀가 떠나는 것을 조용히 지켜보았다`가 228.0/235.576이다.
- **수정 방법**: 넘치는 선택지가 많아 문구를 줄이는 대신 플러그인에서 선택지 버튼 글자만 조정한다. `Plugin.cs` `FitChoiceButtonLabel`은 `GameEventChoice/btn_Choice/txt_ChoiceDec`(이름이 정확히 같은 레거시 Text)에만 적용한다. 처음 본 원래 크기(Best Fit이 켜져 있었으면 `resizeTextMaxSize`=36, 아니면 `fontSize`)를 컴포넌트별로 기억하고 `resizeTextForBestFit=false`, `horizontalOverflow=Overflow`로 한 줄을 유지한다. 값이 들어간 뒤인 `Text.text` setter Postfix에서 번역이 적용된 최종 문자열을 `cachedTextGeneratorForLayout.GetPreferredWidth(문자열, 해당 크기의 GetGenerationSettings) / pixelsPerUnit`로 재어 `rectTransform.rect.width`(235.576) 안에 들어가는 가장 큰 크기를 13 이상에서 고른다. 비례 계산 뒤 실제 폭을 다시 재어 넘으면 1씩 줄이고, 비례 반올림으로 작게 잡혔으면 다음 크기가 들어가는 동안 1씩 올려 가장 큰 크기를 찾는다. 짧은 글자가 다시 오면 기억한 원래 크기에서 다시 계산해 돌아온다. 계산은 Unity를 모르는 순수 함수 `ChoiceLabelFit.ComputeFontSize(원래 크기, 최소, 폭, 측정 함수)`로 분리했다. `CanvasUpdateRegistry.IsRebuildingGraphics()`/`IsRebuildingLayout()`이면 아무 값도 바꾸지 않고 `WaitForEndOfFrame` 뒤 한 번만 다시 계산한다. rect 폭이 0 이하·NaN·무한이면 최소한 Best Fit 해제와 Overflow 설정은 먼저 바꾸고(`Plugin.cs:570-581`), 글자 크기만 그대로 두었다가 `WaitForEndOfFrame` 뒤 한 번 다시 계산한다(글자당 1회 예약, 매 프레임 처리 없음, 그래픽 재구성 도중 fontSize 변경 없음). 기존 `Patch_UGUI_Text_SetText`에 Postfix를 추가하고 `Patch_UGUI_Text_OnEnable`·`PatchRegistration` 등록 방식을 그대로 썼다(새 훅 클래스 없음 → T3 등록 시험 추가 없음). 다른 화면·다른 Text·폰트·조건 안내 문구는 건드리지 않았고 게임 버전·해시는 코드에 고정하지 않았다.
- **선택지 번역 정정 7건(v1.1.2 대비)**: `e1162cc`에서 바꾼 8건 중 寒玉(9021011)은 다른 대사 90210110과 용어집이 寒玉을 `한옥`으로 쓰므로 `찬 옥`을 되돌려 v1.1.2와 같게 했고, 9152011 火熔寒铁은 앞 대사 91520100의 `한철`에 맞춰 `한철을 불로 녹인다`로 바꿨다. 淬体 `몸 단련`은 대사 18(`몸을 단련`)·Event 641(`폭포 단련`)과 일치하고, 仙乐 `선락`은 대사 1088·1089와 Event 731(`선락지성`)과 일치하므로 유지했다. 村霸 `불량배`는 대사 40, 讲道理 `설득`은 대사 45, 舞蹈 `무용`은 Event 419와 일치하며, 铁鞋 `쇠신발`은 다른 사용처가 없어 유지했다. 같은 원문 충돌 없이 `tools/build_merge_index.py` 검사를 통과했다.

| 이벤트 Id | 원문 | 이전 | 이후 |
|---|---|---|---|
| 5001 | 教训村霸 | 촌패를 응징하다 | 불량배를 응징하다 |
| 5003 | 讲道理 | 말이 되네 | 말로 설득하다 |
| 8121123 | 嘲笑舞蹈 | 비웃는 춤 | 무용을 비웃다 |
| 9028011 | 淬体修行 | 체단수행 | 몸 단련 수행 |
| 9067012 | 破解仙乐 | 선악 파해 | 선락 파해 |
| 9152011 | 火熔寒铁 | 불로 녹인 한철 | 한철을 불로 녹인다 |
| 9156011 | 穿上铁鞋 | 철신을 신는다 | 쇠신발을 신는다 |

- **시험(Windows 검증 환경, BelowNormal·창 없이, 가짜 게임 폴더만 사용, 실제 게임·GPU·학습 프로세스 무접촉)**: 최종 후보 ZIP(현재 ZIP `03611D84…`, 이전 ZIP `5C320F2D…`)으로 `tests/run-tests.ps1 -RepoRoot <작업 트리 사본> -Zip <최종 후보 ZIP> -OldZip <v1.1.2 ZIP> -Originals %TEMP%\rc-orig -Work <임시 폴더>` → **ALL PASS**(exit 0). 플러그인 빌드 오류 0·경고 0(32,768 B, 1.1.3.0), 선택지 글자 크기 순수 함수 시험 PASS(긴 글자 축소, 재측정 시 1씩 감소, 비례 반올림 후 가장 큰 크기, 짧은 글자 복귀, 최소 13, 폭 0·음수·측정 0), T3 보조 빌드 모두 오류 0·경고 0. T3 PASS(대상 소실 1개만 skip, 정상 훅 2/2). T7 원본 그대로 18종 53,499필드 차이 0·빠른 경로 바이트 동일 18/18, 파싱 불가 원본 18/18 게임 원문 유지, 게임 변경 시뮬레이션 53,991필드 차이 0·구조 단언 0실패, 이전 병합 코드 회귀 FAIL 재현(식별자 18필드), 대소문자 시험 PASS. T5 **80검사 0실패**(12 시나리오 + k-old-code·l-old-code), 설치 직후 백업 폴더 잔존 0·제거 후 패치 파일 0·게임 폴더 해시 동일.
- **후보 ZIP**: `ReXiuxianKoreanPatch_v1.1.3.zip` — 5,021,631 B, 70파일 구조 유지, SHA-256 `03611d8427f9f3f84747d0fbf633b0c06da820dbd890844ab3e409562ec71f6e`. 이전 후보 ZIP(`7b362cea…`)과 비교해 바뀐 파일 3개뿐이다: `ReXiuxianKoreanPatch/ReXiuxianKoreanPatch.dll`(32,768 B, `a4eba5bb…`→12ac2b8e…), `ReXiuxianKoreanPatch/json/EventInfo.json`(1,081,089 B, `ff515098…`→3b319116…), `ReXiuxianKoreanPatch/merge/index.json`(784,359 B, `ffc7c8dd…`→fb1e2462…). 나머지 67개 항목은 압축 바이트까지 동일하며, ZIP은 바뀐 3개 항목만 새 압축 스트림으로 다시 만들고 중앙 디렉터리 오프셋만 갱신했다. 압축 전 크기 12,092,101→12,094,669 B(+2,568). 시험에서 빌드한 DLL과 ZIP 안 DLL 해시가 같다.
- **배포 DLL 문자열 검사**: ASCII와 UTF-16LE에서 개인 계정 경로·사용자 이름·내부 호스트 이름·실행 번호 문자열 0건(대소문자 무시 포함). 별도 디버그 정보 없이 시험 빌드 설정(`/nostdlib+ /optimize+ /warn:4 /langversion:latest /deterministic /define:RELEASE`)으로 빌드했다.
- **후보 ZIP 교체**: Windows 후보 보관 폴더의 `ReXiuxianKoreanPatch_v1.1.3.zip`을 새 ZIP(03611d84…)으로 바꾸고, 이전 것은 같은 폴더에 `ReXiuxianKoreanPatch_v1.1.3-7b362cea.zip`(7b362cea…)으로 남겼다(`-88f7f579.zip`도 유지). 작업 트리 `dist/ReXiuxianKoreanPatch_v1.1.3.zip`도 같은 SHA-256이다.
- **SHA-256 (이번 변경 파일)**:

```
03611d8427f9f3f84747d0fbf633b0c06da820dbd890844ab3e409562ec71f6e ReXiuxianKoreanPatch_v1.1.3.zip (5,021,631 B, 70파일)
12ac2b8edfcef6c673a3587db43f46961068ab5b4e4361a4d6a7dd97ae48fb65 ReXiuxianKoreanPatch/ReXiuxianKoreanPatch.dll (32,768 B, 1.1.3.0)
fb1e2462f43f80f8f3312fe5eb6639103f29ac3c5423dd2f0279e3999e9eab77 ReXiuxianKoreanPatch/merge/index.json (784,359 B)
3b319116e3affd6d310e974fc4b6961c36443b99edd702fd447eb6a9b4159025 ReXiuxianKoreanPatch/json/EventInfo.json (1,081,089 B)
84e094a549beed9bda72af24258349b7a7583c9fb34ab3e65645c2e6db34d299 src/ReXiuxianKoreanPatch/Plugin.cs (38,838 B)
1d4728387be3d8d10adf2f294b629422cb264d5a950832b52a8b152504aeaa4b src/ReXiuxianKoreanPatch/ChoiceLabelFit.cs (2,076 B)
bb4ccf25c10b8f3a0753aff60072574ce07c4b4ef3ec69b47bff94af0ad431ae tests/run-tests.ps1 (17,729 B)
b3357dcbcad5b770d307551ebd0a21684be77d17bc2dceaac96cd77f1cc2589e tests/choice/Program.cs (3,675 B)
f38815454e72f3787474f9904ba28f84bf1ccdd8dd47856de8a006fffb34a845 SHA256SUMS.txt
a9e3edd193d8400a139a24717dd66418ddde81c9fc5c735edcb3621557726331 RELEASE_NOTES_v1.1.3.md
```

- **문서-코드 충돌**: ① `e1162cc`의 `RELEASE_NOTES_v1.1.3.md:5,27` 및 `HANDOFF.md:6` 자동 축소(Best Fit) 설명 vs 실기 `girl.png`에서 글자가 줄지 않고 인접 버튼 문구와 붙은 결과·실제 코드 → **RESOLVED**(이 절과 RELEASE_NOTES를 직접 크기 계산 방식과 실기 결과로 갱신, 새 방식의 실기 표시는 NOT_RUN으로 명시). ② `RELEASE_NOTES_v1.1.3.md:31`의 예시 `촌패를 응징하다` vs 같은 문서의 5001 이후 `불량배를 응징하다` → **RESOLVED**(현재 표기로 수정). ③ 이전 v1.1.3 HANDOFF 절의 후보 ZIP `88f7f579…`·5,026,547 B·후보 ZIP 재패키징 없음 서술 vs 새 후보 ZIP `03611d84…`·5,021,631 B·`SHA256SUMS.txt` 갱신 → **RESOLVED**(이 절과 새 `SHA256SUMS.txt`·`RELEASE_NOTES_v1.1.3.md`가 최신 상태; 과거 절은 날짜별 역사 기록으로 남김). README의 '버튼/HUD 줄바꿈 교정' 서술은 이번 선택지 글자 크기 조정도 포함하는 기존 범위와 어긋나지 않는다. 그 밖의 새 문서-코드 불일치 없음. 새 방식의 실제 게임 표시는 **PENDING**(NOT_RUN).
- **범위 밖 관찰(미수정)**: 선택지가 아닌 대화 본문 `DialogueInfo`에도 같은 용어의 어색한 번역이 남아 있다(예: 91520100 寒鐵→한철, 50010·50030 村霸→악패). 90210110 寒玉→한옥은 용어집과 일치하는 음차 표기라 오류가 아니다. 이번 과제는 선택지 번역 범위라 고치지 않았다.
- **NOT_RUN**: 실제 게임 실행·BepInEx 로그·화면 확인(게임 실행 금지). 직전 `e1162cc` 후보의 실기 캡처(`girl.png`)는 글자 미축소·인접 접촉을 확인했고, 이번 새 방식은 이 라운드 시점에서 실제 게임에서 아직 확인하지 않았다(이후 실기 결과는 바로 아래 2026-12-25 실기 검증 절 참조). 실기에서 봐야 할 장면: 새 윤회 → 제4년 마을 사건에서 `시장에 놀러 가기`(4040) → 제5년 시장 여자아이 사건(5000) 본문 → 선택지 3개(5001·5002·5003: `불량배를 응징하다`/`그녀를 데리고 도망친다`/`말로 설득하다`)가 버튼 안에서 한 줄로 계산되는지, 다른 해상도(1920×1080 등)와 전체 536개 선택지 표시, 레거시 UGUI Text에서 fontSize 직접 변경·레이아웃 뒤 1회 재계산이 `graphic rebuild` 오류 없이 동작하는지. `dotnet build`(SDK 없음, Roslyn csc 대체), Windows PowerShell 5.1 대화형 콘솔 표시, 후보 ZIP의 공개·태그·릴리스·병합. 이번 작업은 로컬 커밋만 했다.

# 윤회수선전 한국어 패치 v1.1.3 — 실기 검증·공개용 로컬 브랜치 준비(2026-12-25)

- 기준 `feat/installer-prep` `2ace4b6`. 이번 단계에서는 코드와 ZIP을 바꾸지 않고 `RELEASE_NOTES_v1.1.3.md`와 이 문서만 갱신했다. `origin/main`(`1c8fd64`) 위에 공개용 로컬 브랜치 `release/v1.1.3`을 1커밋으로 만들었고 `feat/installer-prep`과 트리가 같다. push·태그·릴리스·병합은 하지 않았다.
- **실기 검증(Windows, Steam 정식판 3458620, 1280×720, ZIP 5,021,631 B `03611d84…`)**: 근거는 로컬 실기 기록 `verification.md`(2026-12-25 KST).
  - (a) 합격. 제5년 시장 여자아이 사건(`river2.png`, `river3.png`, `girl.png`)에서 선택지 세 개가 모두 버튼 안에 들어오고 서로 분리됨. 글자 x=334–480 / 554–701 / 775–922, 버튼 x=327–487 / 547–707 / 767–927, 글자 높이 16/13/22px, 빈 간격 73/73px.
  - (b) 부분 확인. 별도 카드 선택(`threeB.png` 뒤 `year4.png`, `a3.png`)과 제7년 `a5.png`에서 선택지 높이 14/11/20px. 긴 문구 칸이 다시 짧아지는 동일 버튼의 복귀와 추가 이벤트 버튼 2장면 충족은 NOT_RUN.
  - (c) `river2` 최초 관측부터 `river3`, `girla`/`girlb`, `girl`까지 큰 글자 잔류·반복 깜빡임 없음. `girla`/`girlb`는 이미 열린 뒤 재클릭 장면이라 실제 첫 렌더 프레임은 NOT_RUN.
  - (d) 합격. `plugin.log`에 v1.1.3 로드(`JSON=18, Merge=18, Exact=376, Patterns=53, Inline=114, Textures=38, Fonts=OK`), error/exception/graphic rebuild 없음.
  - (e) 합격. 공개 v1.1.2는 환경 경로를 무시하고 기본 경로에 설치(exit 0, 64/64). 실행 전에 이전 플러그인 폴더를 원위치로 복귀해 `originalcheck`/`recovered2` 검증. 분리 사본에 v1.1.3 설치(exit 0, 65/65) 후 원본 분리·사본 실행, 종료 후 원본 재연결, 사본 `uninstall` exit 0. 제거 뒤 남은 259개 항목(`removed.sha256`)은 모두 게임 원본·기존 BepInEx 파일이고 이 패치의 파일은 0개다. `unexpected.sha256`(381개)과 대조하면 제거된 122개는 모두 이 패치의 파일(플러그인 64·전용 설정 1·옛 설치 임시 백업 57)이며 게임 원래 파일·다른 모드는 남았다(로그·캐시 3개는 실행으로 해시 변동). 단 `unexpected.sha256`의 플러그인 64개는 공개 v1.1.2 빌드와 해시가 같고 `merge/index.json`이 없어, v1.1.3 고유 파일 삭제까지 이 대조로 증명되지는 않는다. 제거 자체는 기존 한패를 복원하지 않음. `gameorig=gamerestore=postgame` 317개 `938a5ad8…`, `saveorig=saverestore=postsave` 24개 `1562a35a…`는 상대경로 SHA 목록 기준이며, 별도 원본 복귀·재연결 확인값이지 제거 결과가 아니다.
  - Steam 클라우드: `cloud_log.txt` 01:21:27 AppID 3458620 Upload OK(`GameEventModelOutSideInfo.json`, `GameEventInfo.json`, `NewPlayerInfo.json`), `cloudafter` 변경, 삭제·롤백 없음. 추가 동기화 위험 때문에 1920×1080 재실행은 NOT_RUN. 작업 3개·임시 사본 정리, 공용 감시 유지.
- **문서 갱신**:
  - `RELEASE_NOTES_v1.1.3.md`를 공개용으로 다시 썼다. 실기 결과 반영, `origin/main`에 v1.1.2 릴리스 노트 파일이 없어 v1.1.0·v1.1.1 형식(대응 버전·적용 방식·주요 변경 내역·SHA-256)을 따랐고, v1.1.2 이후 변경(선택지 글자 넘침 수정·번역 정정·설치기/제거기 정리·게임 업데이트 안전 병합)을 포함했다. 내부 후보·커밋 표현을 걷어냈고 배포 파일 대조는 공개 v1.1.2 ZIP과 항목별 SHA-256으로 바꿨다: 추가 3(`install-stage.ps1`, `uninstall-stage.ps1`, `ReXiuxianKoreanPatch/merge/index.json`), 변경 5(`README.md`, `install.cmd`, `uninstall.cmd`, `ReXiuxianKoreanPatch/ReXiuxianKoreanPatch.dll`, `ReXiuxianKoreanPatch/json/EventInfo.json`), 동일 62, 삭제 0.
  - `HANDOFF.md` 6행 정정: rect 폭이 0 이하·NaN·무한이면 Best Fit 해제와 Overflow 설정은 먼저 바꾸고(`Plugin.cs:570-581`), 글자 크기만 그대로 두었다가 `WaitForEndOfFrame` 뒤 한 번 다시 계산한다. 그래픽·레이아웃 재구성 중에는 아무 값도 바꾸지 않고 예약만 한다.
- **공개용 브랜치·배포 사본**: `release/v1.1.3`은 `origin/main` 위 1커밋이며 `feat/installer-prep`과 트리가 같다. 저장소가 ZIP을 추적하지 않으므로(`origin/main` 관례) 브랜치에 ZIP은 넣지 않았다. `.local/release-v1.1.3/`에 ZIP과 `RELEASE_NOTES_v1.1.3.md` 사본을 두고 SHA-256을 대조했다. ZIP `03611d8427f9f3f84747d0fbf633b0c06da820dbd890844ab3e409562ec71f6e`, 릴리스 노트 `a1840a4075c88936975f38dfdd50fe0a3e5342923f83e367cf10d6af3305ea47`.
- **개인 정보 검사**: `origin/main..release/v1.1.3` 추가 줄·커밋 메시지·ZIP 안 텍스트와 DLL(ASCII·UTF-16LE)에서 개인 계정 경로·사용자 이름·홈 디렉터리 경로·Windows 사용자 폴더 경로·내부 호스트 이름·작업 실행 번호 문자열 0건. 공개 계정 `silesfly`는 정상.
- **문서-코드 충돌**: ① 6행의 'rect 폭 0 이하면 값을 바꾸지 않는다' 설명 vs `Plugin.cs:570-581`의 Best Fit·Overflow 선변경 → **RESOLVED**(이번 절과 6행 정정). ② 이전 `RELEASE_NOTES_v1.1.3.md:21`의 '바뀐 파일 3개(직전 후보 대비)' vs 공개 v1.1.2 ZIP 항목별 SHA-256 대조(추가 3·변경 5·동일 62·삭제 0) → **RESOLVED**(공개용 릴리스 노트로 교체). ③ 이전 절의 실기 NOT_RUN 표기 vs 제5년 시장 선택지 3개 합격·로그 오류 없음·설치/제거 exit 0 실기 결과 → **RESOLVED**(이번 절과 공개 릴리스 노트에 반영). ④ 이전 절의 `RELEASE_NOTES_v1.1.3.md` 해시 `a9e3edd1…`는 문서 갱신 전 값 → 이번 절의 `a1840a40…`으로 대체. 그 밖의 새 불일치 없음.
- **NOT_RUN**: 같은 버튼에서 긴 문구 뒤 짧은 문구가 원래 크기로 돌아오는 화면(계산 함수 시험으로만 확인), 맨 처음 그려지는 프레임, 1920×1080, 536개 전체 선택지의 실제 표시, 추가 이벤트 버튼 2장면. 맥북에서 빌드·시험 실행 없음. push·태그·릴리스·병합은 하지 않음.

# 윤회수선전 한국어 패치 v1.1.3 — tests/run-tests.ps1 이전판 ZIP 분리(2026-12-24)

- 기준 `feat/installer-prep` `4643143`(v1.1.3 후보 ZIP 준비) 위의 로컬 작업. push·태그·게시·병합하지 않았다. 시작 시 작업 트리에 커밋하지 않은 변경은 없었다.
- **이전판 ZIP 분리(리뷰 잔여 지적)**: `tests/run-tests.ps1`에 `-OldZip` 인자를 추가하고, `$oldPayload`(116~117행 부근)를 현재 `$Zip`이 아니라 `-OldZip`으로 확장한다. 기본값은 `$RepoRoot\ReXiuxianKoreanPatch_v1.1.2.zip`. 이전판이 없으면 `missing previous release ZIP (-OldZip): <경로>`로 즉시 실패하고, 현재 ZIP과 경로가 같거나 SHA-256이 같으면 각각 명확한 메시지로 throw해 exit 1로 실패한다(같은 판으로 '구판 위에 덮어 설치' 시험이 조용히 통과하지 않는다). 실행 시 현재·이전 ZIP 경로와 SHA-256을 출력한다. 기본 `-Zip`(v1.1.3) 경로는 바꾸지 않았다.
- **검증 (Windows 검증 환경, 창 없이, 가짜 게임 폴더만 사용, 실제 게임·GPU·학습 프로세스 무접촉)**:
  - `pwsh -File tests/run-tests.ps1 -RepoRoot <작업 트리 사본> -Zip <v1.1.3 후보 ZIP> -OldZip <v1.1.2 공개 ZIP 사본> -Originals %TEMP%\rc-orig -Work <임시 폴더>` → **ALL PASS**(exit 0). 출력: current zip `88F7F579…`(v1.1.3 후보), previous zip `5C320F2D…`(v1.1.2). 플러그인 빌드 오류 0/경고 0, T3 PASS, T7 PASS(이전 코드 회귀 FAIL 재현 포함), T5 **80검사 0실패**(12 시나리오 + k-old-code·l-old-code).
  - 부정 시험 3종 모두 exit 1로 즉시 실패: 같은 경로(`-OldZip`=`-Zip`), 다른 경로의 같은 내용 ZIP 복사본(해시 동일), `-OldZip` 생략(기본 경로에 v1.1.2 ZIP 없음) → 각각 `the previous release ZIP must be a different file...`, `the previous release ZIP has the same contents...`, `missing previous release ZIP (-OldZip): ...` 메시지 확인.
  - `dist/ReXiuxianKoreanPatch_v1.1.3.zip`은 다시 만들지 않았다(SHA-256 `88f7f579717cb35c1ba95087c5ef169e51c2745e559bbfac7cf2b882c8d098a1`, 5,026,547 B 그대로). `tests/`는 ZIP에 들어가지 않으므로 후보 ZIP·`SHA256SUMS.txt`는 변경 없음.
- **SHA-256 (이번 변경 파일)**:

```
d37af4e092e1698ce67d4acf90b581aeebb672ee747b27912177d6b2b3d9fa1f tests/run-tests.ps1
```

- **문서-코드 충돌**: 기본 `-Zip`(v1.1.3)을 이전판 비교용 `$oldPayload`로도 확장해 '구판 위에 덮어 설치' 시험이 같은 판 재설치가 되던 코드와 시험 의도가 어긋났다 → **RESOLVED**(`-OldZip` 분리, 기본값 v1.1.2 ZIP 경로, 누락·동일 ZIP 명시적 실패, 이번 검증은 `-Zip` v1.1.3·`-OldZip` v1.1.2로 실행). 그 밖의 새 충돌 없음.
- **NOT_RUN**: 실제 게임 실행·BepInEx 로그·화면 확인, Windows PowerShell 5.1 대화형 콘솔 표시, `dotnet build`(SDK 없음, Roslyn csc 대체), 후보 ZIP의 공개·태그·릴리스·병합. 후보 ZIP 재패키징은 하지 않았다.

# 윤회수선전 한국어 패치 v1.1.3 — 후보 ZIP(2026-12-24)

- 기준 브랜치 `feat/installer-prep` `6ddfa23`. 로컬 커밋만 하고 push·태그·게시·병합하지 않았다. 시작 시 작업 트리에 커밋하지 않은 변경은 없었다.
- **시험 비교 연산자 정정**: `tests/run-tests.ps1`의 대소문자 구분 시험에서 현재 코드 결과(259~260행 부근)와 이전 코드 결과(270~271행 부근)를 `-eq`에서 `-ceq`로 바꿨다. 이전 코드 결과는 이제 '기대와 다르다'가 아니라 구체적 예상 문자열 `$caseExpectedOld = '{"items":[{"Name":"장삼","name":"장삼"}]}'`과 `-ceq`로 비교한다(옛 v1 인덱스는 `Name`/`name`을 구분하지 않고 둘 다 번역한다). 불일치 시 실제 출력을 찍는다. 기본 `-Zip` 경로도 v1.1.3 ZIP 이름으로 맞췄다.
- **판 번호 v1.1.3 정렬**: `src/ReXiuxianKoreanPatch/AssemblyInfo.cs` `AssemblyVersion`·`AssemblyFileVersion` `1.1.3.0`, `AssemblyInformationalVersion` `1.1.3`; `src/ReXiuxianKoreanPatch/Plugin.cs:38` `PluginVersion="1.1.3"`; `install-stage.ps1:170` 어셈블리 버전 검사 `'1.1.3.0'`, `install-stage.ps1:263` 완료 메시지 `v1.1.3`; `README.md:1` 제목·`:14` ZIP 이름; `tests/run-tests.ps1:37` 기본 ZIP 이름; `tests/fixtures/old/install-stage.ps1:164` 수용 버전 `'1.1.3.0'`·`:237` 완료 메시지 `v1.1.3`; `SHA256SUMS.txt`, 이 HANDOFF. 이전 코드 픽스처는 로직을 그대로 두고 현재 빌드 DLL(1.1.3.0)을 받도록 버전 상수만 맞췄다(T5 이전 설치기 회귀 시험이 버전 거부가 아니라 원래 결함으로 실패하도록). `install.cmd`·`uninstall.cmd`는 내용 무변경(`a57b912d…`/`1f55dfc4…`). `README.md:8,23`의 v1.1.1·`RELEASE_NOTES`·아래 과거 절의 해시는 역사 기록이라 그대로 두었다.
- **후보 ZIP**: `ReXiuxianKoreanPatch_v1.1.3.zip` — 5,026,547 B, 70파일(v1.1.2 규칙의 최상위 `README.md`·`install.cmd`·`uninstall.cmd` + `ReXiuxianKoreanPatch` 폴더), SHA-256 `88f7f579717cb35c1ba95087c5ef169e51c2745e559bbfac7cf2b882c8d098a1`. v1.1.2 ZIP에 이번 변경분 7개를 반영했다: 교체 4개(`ReXiuxianKoreanPatch/ReXiuxianKoreanPatch.dll` 신규 빌드 29,184 B `089d4d4f…`, `README.md`, `install.cmd`, `uninstall.cmd`), 추가 3개(`ReXiuxianKoreanPatch/merge/index.json` `5fd96d7f…`, `install-stage.ps1` `bdfb3669…`, `uninstall-stage.ps1` `a56650de…`). 삭제 0. `tests/`·`fixtures/`·`src/`·`tools/`·`.cs`·`.py`·HANDOFF·SHA256SUMS는 ZIP에 없다(70개 entries 검사). `.cmd` 2개 CRLF, `.ps1` 2개 UTF-8 BOM 유지(압축 해제 사본으로 확인).
- **검증 (Windows 검증 환경, BelowNormal, 창 없이, 가짜 게임 폴더만 사용, 실제 게임 폴더는 참조 DLL 읽기만)**:
  - `pwsh -File tests/run-tests.ps1 -RepoRoot … -Zip <공개 v1.1.2 ZIP 사본> -Originals %TEMP%\rc-orig -Work …` → **ALL PASS**(exit 0).
    - 플러그인 DLL 빌드(Roslyn csc, `/nostdlib+ /optimize+ /warn:4 /langversion:latest /deterministic /define:RELEASE`): **오류 0 / 경고 0**, `ReXiuxianKoreanPatch.dll` 29,184 B(어셈블리 1.1.3.0). T3 보조 빌드도 모두 오류 0·경고 0.
    - T3 PASS(옛 루프는 대상 소실 시 0개 등록, 새 등록기는 1개만 skip하고 정상 훅 2/2 등록).
    - T7 PASS: 원본 18종 53,499필드 차이 0·빠른 경로 바이트 동일 18/18, 파싱 불가 원본 18/18 게임 원문 유지, 게임 변경 시뮬레이션 53,991필드 차이 0·구조 단언 0실패. 이전 병합 코드는 식별자 18필드에서 `RESULT FAIL` 재현. 대소문자 시험: 현재 코드 `{"items":[{"Name":"장삼","name":"ZhangSan"}]}` PASS, 이전 코드 `{"items":[{"Name":"장삼","name":"장삼"}]}` PASS(-ceq).
    - T5 **80검사 0실패**, 12 시나리오 + 이전 설치기 회귀(k-old-code·l-old-code) PASS, 설치 직후 백업 폴더 잔존 0·제거 후 패치 파일 0·게임 폴더 해시 동일.
  - 후보 ZIP 자체 검증: zipfile CRC PASS, 새 폴더에 풀어 70개 파일 SHA-256이 ZIP 원본·교체 원본과 모두 일치, v1.1.2 ZIP 대비 추가 3·삭제 0·변경 4개뿐.
  - ZIP에서 꺼낸 `install.cmd`/`uninstall.cmd`로 `%TEMP%` 가짜 게임 폴더 설치→제거 왕복 PASS(둘 다 exit 0, 설치 DLL이 후보 ZIP·신규 빌드와 동일, `merge\index.json`·`install-stage.ps1`·`uninstall-stage.ps1` 포함, 완료 메시지 v1.1.3, 설치 후 백업 폴더 제거, 제거 후 설치 전 파일·폴더 해시 완전 동일). DLL 어셈블리 이름 `ReXiuxianKoreanPatch`·버전 `1.1.3.0` 확인.
  - 후보 ZIP은 작업 폴더 `dist/`(git 미추적)와 Windows 후보 보관 폴더에 같은 SHA-256으로 두었다(양쪽 해시 일치).
- **SHA-256 (v1.1.3 후보 패키지·변경 파일)**:

```
88f7f579717cb35c1ba95087c5ef169e51c2745e559bbfac7cf2b882c8d098a1 ReXiuxianKoreanPatch_v1.1.3.zip (후보)
089d4d4fed216c07c44a6e8dbedf9c61aeece344b210615d00e36941203a359a ReXiuxianKoreanPatch/ReXiuxianKoreanPatch.dll (v1.1.3 빌드, 29,184 B)
5fd96d7f372de61d70123794899bc8d0c4b0f20ea39152daa2a5009b16f6aa14 ReXiuxianKoreanPatch/merge/index.json
bdfb3669f93490fc0735e7b2ad829ab299318d42c135fd90b483290a58dfa6b8 install-stage.ps1
a56650de2128768eb1382b1be84f5760afb54db5fa2f719caa12e678e95344ff uninstall-stage.ps1
ae864dc4607eb5b0776abfab76b5352f1cf065d54697cf99f458fa12e70a75df README.md
d37af4e092e1698ce67d4acf90b581aeebb672ee747b27912177d6b2b3d9fa1f tests/run-tests.ps1
5014fb26f18d50261591172e99f92f1ae2ffd8c2ab779f4888b414fbd00d4f32 tests/fixtures/old/install-stage.ps1
c61b580ebd992a9cfbbf1a9d03bdf7ae85f5bc1b1dfe8352e17adf2fa17152f1 src/ReXiuxianKoreanPatch/AssemblyInfo.cs
a981a50e433171cf6d1fa6a802bb764cc4eb4c10644e5b9194ed913825d044e1 src/ReXiuxianKoreanPatch/Plugin.cs
```

- **문서-코드 충돌**: README·HANDOFF의 현재 판 표기가 v1.1.2인데 이번 빌드는 v1.1.3인 불일치 → **RESOLVED**(위 판 번호 위치 정렬). 이전 절의 'SHA256SUMS.txt가 구 DLL 기준' PENDING은 이번 후보 ZIP 기준으로 갱신해 **RESOLVED**. 그 밖의 새 충돌 없음.
- **NOT_RUN**: 실제 게임 실행·BepInEx 로그·화면 확인(이번 단계는 후보 ZIP 준비까지), Windows PowerShell 5.1 대화형 콘솔 표시, `dotnet build`(SDK 없음, Roslyn csc 대체), 후보 ZIP의 공개·태그·릴리스·병합.

# 윤회수선전 한국어 패치 v1.1.2 — 자동설치기 준비 3차(리뷰 반려 2건)

- 이번 라운드: 리드 리뷰 반려 2건만 고쳤다. 브랜치 `feat/installer-prep`, 기준 `d74c8b9`, push·태그·게시 없음.
- **속성 이름 대소문자 구분**: `src/ReXiuxianKoreanPatch/JsonMerge.cs`의 `props` 집합 비교기를 `StringComparer.OrdinalIgnoreCase`에서 `StringComparer.Ordinal`로 바꿨다(`JsonMerge.cs:72`, 주석 68~71행). 병합 중 속성 이름 조회(`props.Contains(prop.Name)`, `JsonMerge.cs:172`)는 이 집합의 비교기를 그대로 쓰므로 함께 Ordinal이 된다. 생성기 `tools/build_merge_index.py:137`(`if key in props`)와 검증기 `tests/t7/verify_merge.py:45`도 Ordinal(파이썬 dict/set 동등 비교)이라 셋이 같은 규칙이 된다. 대소문자만 다른 필드(`Name`/`name`)는 다른 필드로 보고 게임 원문을 그대로 둔다. 표 이름(`Tables`/`TableProps`)과 해시 비교(`Sha256` hex)는 범위 밖이라 손대지 않았다.
- **시험 추가(대소문자만 다른 필드)**: `tests/run-tests.ps1`의 T7 절에 고정 자료 시험을 넣었다. 인덱스 v2(표 `CaseTable`, props `["Name"]`, 원문 `ZhangSan`→`장삼`)와 게임 JSON `{"items":[{"Name":"ZhangSan","name":"ZhangSan"}]}`로 병합한 결과가 `{"Name":"장삼","name":"ZhangSan"}`와 **문자열 단위로 같아야** 통과한다. 같은 자료로 이전 코드 픽스처(`tests/fixtures/old/JsonMerge.cs`, 옛 코드는 format/1만 읽어 따로 만든 `index-v1.json`을 쓴다)를 돌리면 대소문자만 다른 필드까지 번역되어 기대 문자열과 다른 결과가 나와야 통과한다(대소문자 구분이 실제로 동작을 바꾼다는 재현). 게임 원본 18종 시험(53,499/53,991필드 차이 0)은 Ordinal로 바꾼 뒤에도 그대로 PASS했다.
- **README 백업 서술 정정**: `README.md:24`의 '설치가 끝나면 바로 지웁니다'를 실제 동작으로 고쳤다. `install-stage.ps1:248-254`는 백업을 지우려 시도하고 실패하면 `[안내] 설치 전 폴더 사본을 지우지 못했습니다`만 출력하고 설치를 마친다.
- **시험 결과(Windows 검증 환경, 창 없이, 게임 미실행, `%TEMP%` 가짜 폴더만)**: `pwsh -NoProfile -File tests/run-tests.ps1` → **ALL PASS**(exit 0). DLL 빌드 경고 0/오류 0. T3 PASS. T7 3종 PASS(원본 53,499필드 차이 0·빠른 경로 바이트 동일 18/18 / 파싱 불가 원본 유지 18/18 / 게임 변경 시뮬레이션 53,991필드 차이 0·구조 단언 0실패) + 이전 병합 코드 회귀 FAIL 재현(식별자 18필드) + **대소문자 시험 PASS, 이전 코드는 그 시험에서 기대와 다름 재현**. T5 **80검사 0실패**(12 시나리오, 이전 설치기 회귀 포함) — 설치/제거 스크립트는 바뀌지 않았다.
- **워크트리 `.cmd` 줄바꿈 정정(환경)**: 이 워크트리의 `install.cmd`·`uninstall.cmd`·`tests/fixtures/old/*.cmd`가 `.gitattributes`(`*.cmd text eol=crlf`)와 달리 LF로 체크아웃되어 있었다. LF 상태의 `.cmd`는 cmd.exe가 줄 앞부분을 먹어 `'e_dir'…` 같은 오류를 내며 설치가 실패했다(맥북 메인 체크아웃은 CRLF라 정상). 파일 내용은 바꾸지 않고 줄바꿈만 CRLF로 되돌렸다(`git status`·`git diff`상 변경 없음). 시험은 CRLF 사본으로만 의미가 있다.
- **SHA-256(작업 트리, CRLF 기준)**: `JsonMerge.cs` `460a51ee957e3414a312a02d1d5a9b74b1008f61d4cf4e44bbaa1849a36190a6` / `README.md` `6e83e1be9a715687f02236a1a993b4dbc484cc5afcbd027b0a0d59dec9203cf1` / `tests/run-tests.ps1` `e4623248de1b9ea9f7b196add6df6d6ca5f1f91a1a80a521aa72f2e23b9d2135`. 스크립트는 내용 무변경: `install.cmd` `a57b912dfe784ab14f3f83e376d02d056ab25257c1e8581ec3bf4b3312dbf671`, `uninstall.cmd` `1f55dfc46331bc678dcd89fdf24b544249a846d6586253f2ac20481d196d0ca3`.
- **NOT_RUN**: 실제 게임 실행·BepInEx 로그·화면 확인, Windows PowerShell 5.1 대화형 콘솔 표시, `dotnet build`(SDK 없음, Roslyn csc 대체), 배포물 ZIP 재패키징(새 릴리스 때), `SHA256SUMS.txt` 갱신.
- **문서-코드 충돌**: README '설치 후 백업을 바로 지운다' vs 실제 동작(지우기 실패 시 경고만) → **RESOLVED**(이번 라운드 README:24 수정). 2차 HANDOFF의 `install.cmd` 해시 `bdf0ea3e…`는 LF 워크트리 사본 기준이었다(현재 CRLF 사본 `a57b912d…`, 내용 동일) → **RESOLVED**(이 절에 기록).

# 윤회수선전 한국어 패치 v1.1.2 — 자동설치기 준비 2차(리뷰 반려 수정)

- 이번 라운드: 리드 리뷰 반려 5건(P1×3, P2×2)만 고쳤다. 브랜치 `feat/installer-prep`(기준 `bbf43e9`), push·태그·게시 없음.
- **백업 의미 정리(설치/제거)**: `BepInEx\plugins\ReXiuxianKoreanPatch`는 언제나 이 패치의 이전 판이라 되돌리면 옛 판이 되살아난다. 이제 백업(`BepInEx\ReXiuxian-backup\state.txt` + `previous\`)은 **설치 도중 실패했을 때 되돌리는 용도로만** 쓴다. 설치가 끝나면 바로 지운다. `uninstall-stage.ps1`은 패치 폴더·소유 표시가 확인된 백업 폴더·cfg를 지우고 아무것도 되돌리지 않는다(옛 판 위에 설치 후 제거해도 한패 파일 0개, 같은 판 두 번 설치 후 제거해도 0개, 제거 두 번도 exit 0). 다른 도구의 `ReXiuxian-*` 폴더는 이름만 같으면 남긴다.
- **이동 직후 중단 복구**: 소유 표시(`state.txt`)를 폴더 이동 **전에** 쓴다. 다음 설치가 시작될 때 백업 폴더가 남아 있으면 ① `previous\`가 있고 패치 폴더가 없으면 먼저 제자리로 되돌리고 ② 마커만 있는 빈 백업은 지우고 ③ 진행한다. 단계별 저널 파일은 만들지 않는다. 옛 판(v1.1.2) 설치기가 남긴 마커 없는 `previous\`도 DLL 어셈블리 이름으로 소유를 확인해 복구한다(그 전에는 '이 패치가 만든 폴더가 아니어서 중단'으로 막혔다).
- **JSON 병합을 속성 이름으로 제한**: `merge/index.json` 형식을 `rexiuxian-json-merge/2`로 올리고 표마다 `props`(실제 번역이 일어난 속성 이름 목록, 배열 안 문자열은 배열을 가진 속성 이름)를 저장한다. 병합은 `props`에 있는 속성의 필드만, 그 필드의 원문 해시가 일치할 때만 바꾼다. 그래서 게임이 새로 넣은 식별자 필드 값이 기존 문장과 같아도 번역되지 않는다. 행 번호·전체 경로는 쓰지 않는다. `tools/build_merge_index.py`가 props를 뽑고, 생성 시 자기 병합 규칙으로 원본→한국어 재현까지 검사한다. `install-stage.ps1` 검증도 format/2 + props 비어있지 않음·중복 없음까지 본다.
- **시험 보강(P2)**: `tests/t7/verify_merge.py`가 ① 원본 그대로 모드에서 빠른 경로 결과가 한국어 JSON과 바이트 동일인지(다르면 FAIL) ② 게임이 바뀐 모드에서 비강제 호출과 강제 병합 결과가 바이트 동일인지 ③ 신규 항목의 모든 필드가 게임 원문 그대로인지 ④ 신규 식별자 필드(`HyupNewId`)와 원문이 바뀐 문장이 번역되지 않았는지 실제로 검사한다. `docs` 필드 대조 오라클도 props 규칙으로 갱신.
- **PowerShell 5.1 한글(P2)**: `install-stage.ps1`·`uninstall-stage.ps1`(과 시험 .ps1)을 UTF-8 BOM으로 저장했다. `tests/run-tests.ps1`이 배포물 사본의 BOM 유지와, PowerShell 5.1이 그 파일을 파싱해 한글 문자열을 제대로 읽는지(`codepage-probe.ps1`, AST 문자열 상수 확인)를 실제로 검사한다. `.gitattributes`에는 `*.cmd`만 규칙이 있어 git이 BOM을 바꾸지 않는다(커밋 후 `git cat-file`로 확인).
- **시험 결과(Windows 검증 환경, 창 없이, 게임 미실행, `%TEMP%` 가짜 폴더만)**: DLL 빌드 경고 0/오류 0.
  - T3: PASS(구 코드 형태는 등록 0개 재현).
  - T7: 원본 그대로 18종 53,499필드 차이 0·빠른 경로 바이트 동일 18/18 / 파싱 불가 원본 게임 원문 유지 18/18 / 게임 변경 시뮬레이션 53,991필드 차이 0·빠른/강제 바이트 동일 18/18·신규 식별자 필드 18/18 번역 안 됨.
  - T7 회귀(이전 `bbf43e9` 병합 코드 + v1 자료): 시뮬레이션 18종에서 정확히 식별자 필드 1개씩(18필드)이 번역되어 **FAIL 재현**(신규 시험이 옛 코드를 잡는다).
  - T5: **80검사 0실패**, 12개 시나리오 — a 내장 BepInEx만 / b 다른 모드 / c 옛 판 위 설치 후 제거(한패 0개) / c2 같은 판 두 번 설치 후 제거(0개) / c3 제거 두 번(exit 0, 0개) / d 한자 경로 / e 다른 모드+옛 판 / f 옛 임시 폴더(소유 확인분만 삭제, 남의 것 보존) / g 이동 직후 중단(마커 없음) 복구 / h 마커만 남은 중단 복구 / h2 새 폴더 설치 후 백업 삭제 전 중단 복구 / i·j 거부(`merge` 없음, 남의 백업 폴더) 각각 게임 폴더 무변화. 모든 시나리오에서 `BepInEx` 구성·파일 해시가 기대와 동일, 설치 직후 백업 폴더 잔존 0.
  - T5 회귀(이전 설치기 `bbf43e9` 스크립트 + v1 자료): 옛 판 위 설치→제거 시 옛 DLL이 plugins에 되살아남(1개)·중단 상태에서 재설치가 exit 1로 거부되어 **기대대로 실패 재현**.
- **자료·배포물 크기**: `merge/index.json` 783,947→784,330 B(+383), props 28개·texts 4,360개. 배포물 70파일 12,088,164→12,091,317 B(+3,153). 플러그인 DLL 28,672→29,184 B. 시험 전용 고정자료 `tests/fixtures/old/`(이전 커밋 스크립트 4종 + `JsonMerge.cs` + v1 자료 변환기, 25 KB)는 배포물에 넣지 않는다.
- SHA-256: `merge/index.json` `5fd96d7f372de61d70123794899bc8d0c4b0f20ea39152daa2a5009b16f6aa14` / `ReXiuxianKoreanPatch.dll` `819221e5e0551d082a3c6f11cd9d5739305058e59e14510ca4d51972e0d95290` (29,184 B, 1.1.2.0). 나머지 파일 해시는 커밋 후 `git show`로 확인한다.
- NOT_RUN: 실제 게임 실행·BepInEx 로그·화면 확인, Windows PowerShell 5.1 대화형 콘솔에서 사용자가 보는 출력(파싱·문자열 확인만 했다), `dotnet build`(SDK 없음, Roslyn csc 대체), SmartScreen·백신, 새 zip 패키징.
- 문서-코드 충돌: README '제거 시 제자리 복원' vs 새 제거 동작 → **RESOLVED**(README '제거 방법'·'게임이 업데이트된 뒤' 수정). HANDOFF 1차 기재의 '백업을 되돌린다' → **RESOLVED**(이 절이 대체). 설계 §4 T5 '금고·윤회' 중 이 저장소는 윤회만 → **PENDING**(리드 판단). `SHA256SUMS.txt`는 구 DLL 기준 → **PENDING**(새 릴리스 때 갱신).

# 윤회수선전 한국어 패치 v1.1.2 — 자동설치기 준비(T3·T5·T7)

- 작업 위치: 브랜치 `feat/installer-prep`, git worktree `.local/wt-installer` (기준 커밋 `1c8fd64`, `.local/`는 `.git/info/exclude`에 추가). 설계 근거: 로컬 설계 문서 §3③(BepInEx 3종), §4 T3·T5·T7. 커밋 해시는 리드 보고에 적는다(문서 자체에 자기 해시를 넣지 않는다).
- **T3 (훅 보호)**: `Plugin.cs`의 Harmony 등록 반복문을 `src/ReXiuxianKoreanPatch/PatchRegistration.cs`의 `RegisterAll`로 분리하고 `GetCustomAttributes(typeof(HarmonyPatch))`를 클래스별 try 안으로 옮겼다. 대상 형식이 사라지면 그 훅만 빠지고 나머지는 등록된다. 시험 `tests/t3` (Windows 검증 환경, PASS): (1) 구 코드 형태(1c8fd64 `Plugin.cs:92-101`)는 형식이 사라진 훅에서 예외가 나 **등록 0개**, (2) 새 코드는 그 클래스 1개만 건너뛰고 정상 어셈블리 훅 2/2 등록. 시험은 `MissingTargets.dll`을 배포하지 않는 실제 어셈블리로 속성 실체화 실패를 재현한다.
- **T5 (제거 정리)**: `install.cmd`/`uninstall.cmd`를 얇은 래퍼로 바꾸고 실제 작업은 같은 폴더의 `install-stage.ps1`/`uninstall-stage.ps1`이 한다(같은 위치에 두어야 함, `-ExecutionPolicy Bypass`로 호출). 배포물 검사 항목은 v1.1.2와 동일 + `merge\index.json`(format/18종/sha256/texts) 검사 추가. 설치기는 ① 이름과 내용(안에 든 DLL의 어셈블리 이름)으로 이 패치 것임을 확인한 옛 `BepInEx\ReXiuxian-install-*`만 정리, ② 확인 안 되는 폴더는 남기고 안내, ③ 설치 전 패치 폴더를 `BepInEx\ReXiuxian-backup`(`state.txt` 마커, `previous\`=설치 전 내용)으로 옮김, ④ 새 폴더 설치, ⑤ 임시 폴더 삭제. 설치 실패·거부 시 임시 폴더와 게임 폴더를 설치 전과 동일하게 되돌린다. `uninstall.cmd`는 패치 폴더 삭제 → 백업 폴더 복원(`previous`가 있으면 제자리로) → 백업 폴더·`BepInEx\config\com.hyupwiki.rexiuxian.koreanpatch.cfg` 삭제 → 옛 임시 폴더 정리 → 잔여 확인 순서로 동작한다. 다른 모드와 게임 원래 BepInEx 파일은 어느 경로에서도 지우지 않는다. README의 '즉시 원복' 문구를 실제 동작으로 교체.
- **T7 (JSON 항목 병합·텍스처 크기 대조)**: JSON 18종을 통째로 덮는 경로를 없앴다. `merge/index.json`(파일별 원문 SHA-256·UTF-16 길이 + 원문 64비트 SHA-256 → 한국어 표, 783,947 B, 게임 원본 JSON은 미포함)을 쓰고 `src/ReXiuxianKoreanPatch/JsonMerge.cs`가 `TextAsset.text` 후킹 시점에 판정한다. 원본 해시가 같으면 한국어 테이블 그대로(빠른 경로). 다르면 게임 JSON을 읽어 원문 해시가 일치하는 **문자열 필드만** 한국어로 바꾸고 나머지 필드·항목·키는 게임 원문을 둔다. 파싱 실패·병합 실패·인덱스 없음이면 게임 원문. 게임이 새로 넣은 항목/필드는 남는다. 텍스처 38종은 게임 원본 텍스처 크기가 한국어 PNG 크기와 같을 때만 교체한다(게임 설치본 실측: 38/38 동일 → 현 동작 유지). 진단용 `Debug: ForceJsonMerge`(BepInEx cfg)로 병합 경로를 강제할 수 있다. 자료 생성기 `tools/build_merge_index.py`(원본 18종 + 한국어 18종 → index, 비-문자열 차이 또는 파일 내 같은 원문→다른 번역이 있으면 exit 1), 원본 추출기 `tests/extract_original_json.py`(게임 `StreamingAssets\json` 번들을 **읽기만** 하고 TextAsset 바이트를 그대로 저장).
- **검증(Windows 검증 환경, 전부 창 없이 `pwsh -File tests/run-tests.ps1`, 게임 미실행·실행 중 프로세스 미접촉)**: DLL 빌드 경고 0 / 오류 0 (Roslyn csc 5.5, csproj와 같은 참조 집합: 게임 `Managed`·`BepInEx\core` 복사본, `/nostdlib+`). T3 PASS. T7 원본 그대로 강제 병합: 18종 **53,499필드, 필드 차이 0**, 빠른 경로 결과가 한국어 JSON과 바이트 동일 **18/18**. T7 시험 원본(항목 추가·필드 추가·원문 변경을 18종 전부에 적용): 18종 **53,973필드, 필드 차이 0**, 새 항목·새 필드 잔존 및 새 항목 문장 원문 유지·바뀐 문장 원문 유지 구조 단언 0실패. T7 병합 실패 경로: 18종 게임 JSON을 3/5 길이로 자른(파싱 불가) 원본을 강제 병합 → **18/18 게임 원문 그대로**, 한국어가 섞이지 않았다. T7 예상값은 `merge/index.json`만 보고 규칙을 따로 구현한 Python 오라클(`tests/t7/verify_merge.py`)로 계산해 C# 결과와 비교했다. T5 **29검사 0실패**: (a) 내장 BepInEx만 (b) 다른 모드 동반 (c) 구 v1.1.2 설치 폴더 (d) 한자 경로(`轮回修仙录 中文 테스트`) — 각각 설치→제거 후 파일 목록·SHA-256·디렉터리 구성이 설치 전과 완전 동일, 남은 설치 폴더 0; (e) 확인되는 옛 임시 폴더만 삭제 + 확인 안 되는 폴더 보존; (f) `merge\index.json` 없는 배포물 거부(exit 1) + 게임 폴더 무변화; (g) 남의 `ReXiuxian-backup` 폴더가 있으면 설치 거부(exit 1) + 게임 폴더 무변화.
- 병합 자료 숫자: 원본 대비 문자열 차이 5,796필드 → 파일별 중복 제거 후 **4,360개** 원문 해시 항목. 파일 안에서 같은 원문이 서로 다른 번역을 갖는 충돌 0(빌드 시 exit 1로 막는다). 원본 JSON 18종 1,782,000 B → index 783,947 B(44%).
- 배포물 크기: 파일 67→70(추가: `ReXiuxianKoreanPatch\merge\index.json`, `install-stage.ps1`, `uninstall-stage.ps1`). 압축 전 11,286,529→12,088,164 B(+801,635, +7.1%). Deflate 재압축 기준 4,693,943→5,040,748 B(+346,805, +7.4%). 새 zip은 아직 만들지 않았다(푸시·릴리스 금지).
- SHA-256 (이번 변경): `ReXiuxianKoreanPatch.dll` `2cfedd461747d9b74e479700700e2ecad996dee5dbecfa32e33c274de683f5d` (28,672 B, AssemblyName `ReXiuxianKoreanPatch` 1.1.2.0) / `merge/index.json` `9c9e5ea9f9663152083b929b3a6d96d30d93abbf990a4c4c2e18b29400296204` / `install.cmd` `bdf0ea3ec148612da17503bb6518e4133961bfd886ffda6625eec4b9e67eb00a` / `uninstall.cmd` `e68a7c88f315a7887b6b24d4b30fa9745fe79167e011be2084fc4f61ce3cbb09` / `install-stage.ps1` `8448430be970e395ac6e0b8a135caaa3a4dcb7e41d704eca64523b4ab3961f53` / `uninstall-stage.ps1` `a05720837dbc830994738d53c963bad7536ce975fe8e7af70c8fadf764272e62` / `README.md` `6b93e7448f2f687dbb6567c89b3b36a88de76dc39ef170d1610507aa02b051f4` / `Plugin.cs` `2d47119af184abfc1b3d2ebba46d135bf35ca8ef98679bd04357757879bdc4f3` / `JsonMerge.cs` `f38a74fd3fe5dbad2541fbc5bd77f140206292d9980f863cfa3e86d4ab4c4bdd` / `PatchRegistration.cs` `428e8e05d21bb719c64f46243eae4027d43eb64769dd2da861d90dd38a6e344b` / `tools/build_merge_index.py` `0a36a795c9cb53cf9a11a72c75ed7a3bd8b0a12c5d8a53eb759018a1c60cc05d` / `tests/run-tests.ps1` `3addaa956c40de36b999498d15ea2920cd3a28383aeb20ca1da01cb9428ad158` / `tests/t7/verify_merge.py` `5b6400be6f0de43e92bb022efd3d5bb6ebb1761028c1c6e25ee4bd906e932f1f` / `tests/t7/Driver.cs` `21b9ad96ed3eeac09382d9e1a7704c228e56adc29656612fc5d08003e223962f`.
- NOT_RUN: 실제 게임 실행·BepInEx 로그·화면 확인(이번 범위 밖, 게임 미실행). Windows PowerShell 5.1의 대화형 콘솔 한글 표시(시험은 cmd 리다이렉트 캡처라 콘솔 코드페이지 이중 변환으로 로그에 깨져 보임 — 실제 콘솔 표시는 미확인). `dotnet build`(csproj 경로): Windows 검증 환경에 .NET SDK가 없고 `refs/`는 커밋 대상이 아니라 Roslyn csc로 빌드했다. SmartScreen·백신 반응, 패키징된 새 zip 검증.
- 문서-코드 충돌: README '즉시 원복' vs `install.cmd:19-21,48`의 `previous` 잔존 → **RESOLVED**(T5). README에 JSON 통째 교체 설명 없음 vs `Plugin.cs:616-627` 통째 교체 → **RESOLVED**(T7, README에 부분 적용 절 추가). 설계 4절 T5가 '금고·윤회' 두 저장소를 묶는데 이번 저장소는 윤회만 처리(금고분은 별 저장소) → **PENDING**(리드 확인). `SHA256SUMS.txt`는 v1.1.2 릴리스 ZIP·구 DLL 기준이라 이번 새 DLL 해시와 다름 → 의도적으로 갱신하지 않음(새 zip 미생성), 새 릴리스 때 갱신 필요 → **PENDING**.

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
