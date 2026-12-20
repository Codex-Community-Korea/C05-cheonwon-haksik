# 천원의 히어로

**Campus War: AI Game Build** · 2026년 12월 20일 · 서울대학교 39동

| 조 | 팀 번호 | 팀명 |
|---|---|---|
| C조 | C05 | 천원학식 |

친구와 천원학식을 먹으러 가는 길에 대학 4년을 지나가는 횡스크롤 게임입니다.

## 실행

- **Windows**에서 [play.cmd](play.cmd)를 더블클릭합니다. Godot 4.5.1 실행 파일을 `%LOCALAPPDATA%\CheonwonGodot\Godot_v4.5.1-stable_win64.exe`에 두거나 `godot.exe`로 PATH에 등록해 주세요.
- **Godot 4.5.1**에서 [project.godot](project.godot)을 열어 리소스 가져오기가 끝나면 F5를 누릅니다.
- 시작 화면에서 **Space**를 누르면 프롤로그가 시작됩니다. 집 앞에서 랜턴을 들고 나온 뒤 오른쪽으로 이동하세요.

## 조작

| 키 | 동작 |
| --- | --- |
| ← / → | 이동 |
| Space / ↑ | 점프. 컷 장면에서는 Space로 다음 컷 보기 |
| ↓ | 슬라이딩 |
| E | 친구 합류, 가로등 점등, 장애물별 상호작용 |
| F11 | 전체 화면 전환 |

[학년별 플레이 가이드](docs/PLAYTHROUGH.md)에서 거울 퍼즐, 종이 비행, 연구실 탈출, 취업 준비 구간의 진행 방법을 확인할 수 있습니다.

## 프로젝트 구조

| 위치 | 내용 |
| --- | --- |
| [prologue/](prologue/) | 시작 씬 `player.tscn`, 타이틀, 프롤로그 컷과 공통 재생 코드 |
| [game/](game/) | 플레이 씬 `spring.tscn`, 구간 전환 `opening.gd`, 학년별 코드, 모션과 사운드 |
| [epilouge/](epilouge/) | 엔딩 씬 `ending.tscn`, 회상 컷과 쿠키 두 버전 |
| [assets/](assets/README.md) | 배경, 캐릭터, 음원, 디자인 원본과 모션 출처 |
| [tests/](tests/) | 시작 화면, 게임 진행, 쿠키 자동 검사 |
| [docs/](docs/) | [심사표](docs/EVALUATION.jpg), [배경 미리보기](docs/backgrounds.html), [Codex 활용 기록](docs/CODEX_LOG.md) |

[스토리보드](STORYBOARD.md)와 [팀 작업 지침](AGENTS.md)은 루트에 있습니다. 개인 보관용 원본은 Git과 Godot에서 제외한 `local-originals/`에 둡니다.

## 개발 및 검증

- 프롤로그부터 3학년까지 P로 다음 구간에 진입합니다. 봄 캠퍼스에서는 2, 3, 4로 배경을 둘러보고 1 또는 Esc로 돌아옵니다.
- [cookie-1.cmd](cookie-1.cmd)는 원화 버전, [cookie-2.cmd](cookie-2.cmd)는 인게임 버전의 쿠키를 바로 재생합니다.

프로젝트 루트에서 Godot 4.5.1로 실행합니다. 각 검사에 성공하면 `TITLE PASS`, `SPRING PASS`, `COOKIE PASS`가 출력됩니다.

```sh
godot --headless --editor --import --path .
godot --headless --path . --script tests/check_title.gd
godot --headless --path . --script tests/check_spring.gd
godot --headless --path . --script tests/check_cookie.gd
```

## 최근 Codex 작업

시작 화면에서 `game_start.mp3`만 반복 재생하도록 변경했습니다. Godot에서 Space 입력 후 음악 종료와 프롤로그 바람·알람 재생을 확인했습니다.

시작 화면에 고운바탕 Bold와 고운돋움을 적용하고 Godot에서 글자 배치와 Space 입력을 확인했습니다.

코드와 문서를 분리하고 사용하지 않는 구형 이미지와 프롤로그 영상을 저장소에서 정리했습니다. 캐시 없이 Godot 자동 검사 3종과 브라우저 배경 미리보기를 확인했습니다. [전체 작업 기록](docs/CODEX_LOG.md)
