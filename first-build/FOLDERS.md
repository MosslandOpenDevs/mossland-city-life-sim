# 폴더 안내

파일은 아래에 정한 자리에만 둔다. 새 종류의 파일이 생기면 먼저 이 표에 자리를 정하고 나서 넣는다.

문서와 주석 안의 `game/`, `design/`, `art-prompts/` 같은 경로는 `first-build/`를 기준으로 합니다.

```
first-build/
├─ FOLDERS.md              이 문서
├─ ../rewrite/design/     공식 게임 기획 (Codex 담당: GAME_DESIGN, DECISIONS, ROADMAP, SCREEN_PLAN)
│
├─ design/                글로 된 모든 것
│  ├─ notes/              제작노트 (정한 것, 배운 것, 팀, 사용자 취향)
│  ├─ research/           사이트, 참고작, 시세 출처 같은 조사 자료
│  └─ script/             시나리오 원고 (게임 데이터로 옮기기 전)
│
├─ game/                  고도 프로젝트 (project.godot이 여기)
│  ├─ (기능별 폴더)        장면, 스크립트, 그 장면만 쓰는 그림을 한 폴더에
│  ├─ data/               수치, 대사, 시세 데이터 파일
│  ├─ tools/              데이터를 만드는 파이썬 도구(대본 원고 → data/script JSON). `.gdignore`로 고도가 읽지 않음
│  └─ assets/             게임에 들어가는 그림, 소리, 폰트 (채택본만)
│     └─ art/info/        내 정보 판 그림(표정 얼굴 5, 집, 일)
│
├─ art-prompts/           생성에 쓴 지시문과 채택 이유
├─ 아트/원본/             채택된 그림의 큰 원본, 작업 파일 (이 묶음에는 없음)
│
├─ test-output/ [git 제외] 시안, 시험 판, QA 기록
├─ 레퍼런스/    [git 제외] 참고 이미지, 스크린샷 (이 묶음에는 없음)
└─ export/      [git 제외] 웹·앱 빌드 결과
```

## 이름 규칙

| 자리 | 규칙 | 예 |
|---|---|---|
| `design/` 아래 | 영어 소문자와 줄표. 순서가 있으면 두 자리 번호 | `notes/ui-rules.md`, `research/art-research-town-map.md` |
| `game/` 안 | 영어 소문자와 밑줄(고도 경로와 웹 내보내기를 안전하게) | `game/life/hunger_bar.tscn`, `game/data/prices.json` |
| `아트/` | 한글 가능. 같은 인물은 한 폴더 | `아트/원본/나PD/기본표정.png` |
| `test-output/` | 담당별 폴더 | `test-output/art/`, `test-output/qa/`, `test-output/game/` |

## 정리 규칙

- 시험 판은 `test-output/`에서만 만든다. 채택된 것만 본편 자리(`game/assets/`, `아트/원본/`)로 옮긴다.
- 옛 판은 결과 한 장만 남기고 지운다. 같은 이름에 `_최종`, `_진짜최종`을 붙이지 않는다. 판이 바뀌면 git이 기억한다.
- 루트에는 위의 네 파일 말고 새 파일을 두지 않는다.
- 다 쓴 임시 파일은 그 작업을 끝낼 때 지운다.
