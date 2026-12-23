# 폴더 안내

파일은 아래에 정한 자리에만 둔다. 새 종류의 파일이 생기면 먼저 이 표에 자리를 정하고 나서 넣는다.

문서와 주석 안의 `game/`, `design/`, `notes/` 같은 경로는 `rewrite/`를 기준으로 합니다.

```
MossLandCity/
├─ FOLDERS.md             이 문서
│
├─ rewrite/               다시 쓴 판
│  ├─ design/                공식 게임 기획 (Codex 담당, Claude는 고치지 않음)
│  ├─ notes/                 개발노트(dev-notes): 기술 설계, 배운 것, 기획에 올릴 질문 · 글자판 사용법(text-mode-guide, Codex용)
│  ├─ game/                  새 고도 프로젝트 (project.godot이 여기)
│  │  ├─ autoload/           오토로드 Game 하나 (상태·저장)
│  │  ├─ core/               게임 규칙 (화면과 떨어진 순수 계산)
│  │  │  └─ actions/         행동 미리보기·실행 (근무·활동·계약)
│  │  ├─ ui/                 화면 (main.tscn이 화면 관리자)
│  │  │  ├─ screens/         화면 한 장씩 (시작·선택·메인·목록 등)
│  │  │  ├─ parts/           여러 화면이 같이 쓰는 조각 (확인창·글꼴·색)
│  │  │  └─ stage/           메인 무대: 장소별 장면 그림(코드 도형)·인물 실루엣·재생·보상 반응·해설 말풍선
│  │  ├─ data/               수치·문구 데이터 (시험값 표시)
│  │  │  └─ ui/              화면 테마(theme_*.json)·테마 목록·그림 짝(look.json)
│  │  ├─ assets/fonts/       한글 글꼴 줄인 판 + 사용 허가문
│  │  ├─ tools/              개발용 도구 (글꼴 줄이기, 글자 판 play_cli·시뮬), 내보내기에서 뺌
│  │  └─ tests/              자동 시험
│  ├─ export/      [git 제외]
│  │  ├─ web/                웹 빌드 결과 (index.html)
│  │  ├─ qa/                 시험 사진
│  │  │  └─ mockups/         디자인 시안 비교 사진(tools/shot_themes.gd, 단순화 메인 tools/shot_main.gd)
│  │  └─ cli/                글자 판 저장(save_*.json)·마지막 출력(last_*.txt)·시뮬 결과(sim_*.md)
│
└─ first-build/           Codex 기획 이전에 만든 모든 것 (보관만, 쓰지 않음)
```

## 이름 규칙

- `game/` 안은 영어 소문자와 밑줄만 쓴다. 고도 경로와 웹 내보내기를 안전하게 하기 위해서다.
- 그 밖은 한글을 써도 된다.
