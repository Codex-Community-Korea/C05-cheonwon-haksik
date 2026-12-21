[▶ 천원의 히어로 웹에서 바로 플레이](https://cheonwon-hero-c05.stunninghippo32.chatgpt.site)

PC는 Space로 시작 · 스마트폰은 가로 화면에서 **시작** 터치 · 첫 로딩 약 80MB

**[▶ 게임 플레이용 프로젝트 다운로드 (ZIP)](https://github.com/Codex-Community-Korea/C05-cheonwon-haksik/archive/refs/heads/main.zip)** · [Godot 4.5.1 다운로드](https://godotengine.org/download/archive/4.5.1-stable/) · [학년별 공략](docs/PLAYTHROUGH.md) · [Codex 활용 기록](docs/CODEX_LOG.md)

# 천원의 히어로

**Campus War · C조 C05 천원학식** | 1인용 횡스크롤 퍼즐 어드벤처

> “내일 천원학식 먹을 거야?”

친구와 아침을 먹으러 가는 짧은 길 위에 대학 4년이 펼쳐집니다. 학년이 오를수록 발걸음은 느려지고 곁에서 함께 뛰던 친구는 조금씩 흐려집니다. 함께 장애물을 넘을 때마다 작은 빛이 주인공에게 스며듭니다.

## 게임 시작

스마트폰은 왼쪽의 ← →로 이동하고 오른쪽의 ↑ ↓로 종이 방향을 조절하세요. ↓는 슬라이딩, **점프**는 Space와 같은 동작입니다. 이동하면서 **E**를 누르거나 길게 누를 수 있습니다.

위 ZIP은 **PC용 Godot에서 실행하는 프로젝트**입니다.

1. ZIP 압축을 풀고 Godot 4.5.1에서 **가져오기**를 눌러 `project.godot`을 선택합니다.
2. 리소스 가져오기가 끝나면 **F5**로 실행하고 제목 화면에서 **Space**를 누릅니다.
3. 집을 나서면 오른쪽으로 이동하세요. 친구 앞에서 **E**를 누른 뒤 가로등 앞에서 **E**를 다시 누르면 봄이 시작됩니다.

| 키 | 동작 |
| --- | --- |
| ← → | 이동 |
| Space / ↑ | 점프. 컷 장면에서는 Space로 다음 컷 보기 |
| ↓ | 슬라이딩 |
| E | 친구 합류와 상호작용. 장애물에 따라 한 번 누르기, 길게 누르기, 연타 |
| F11 | 전체 화면 전환 |

## 네 학년에서 모은 기억

| 구간 | 플레이 | 기억을 얻는 순간 |
| --- | --- | --- |
| 1학년 · 봄 캠퍼스 | 친구와 함께 E와 →를 누르며 술병 밀기 | 술병이 구덩이에 떨어져 길이 열릴 때 |
| 2학년 · 열람실 | E로 종이에 올라 방향키로 고리를 통과하고 장애물 피하기 | 두 번째 비행을 마치고 E로 내릴 때 |
| 3학년 · 연구실 | 압착기와 배관을 피해 연구실 통과하기 | 첫 문 앞에서 E를 길게 눌러 렌치로 문을 열 때 |
| 4학년 · 겨울 도시 | E를 연타해 이력서를 밀고 넥타이에 매달려 건너기 | 서류 발판 정상의 빛나는 편지에 닿을 때 |

마지막 시계를 지나면 **10초 안에 식당**에 도착하세요. 가로등의 빛이 화면을 채운 뒤 네 가지 기억이 비눗방울 속에 하나씩 돌아옵니다. **The End 뒤에도** 첫 장면과 이어지는 쿠키가 있습니다.

## Codex 활용

캐릭터의 협동 동작, 종이 비행 퍼즐, 기억을 수집하고 회상하는 연출을 Codex와 함께 구현했습니다. 시작 화면부터 엔딩과 쿠키까지 입력과 장면 전환을 자동 테스트로 확인했습니다. [작업별 변경과 검증 기록 보기](docs/CODEX_LOG.md)

<details>
<summary>개발자용 실행 방법과 테스트</summary>

Windows에서 `godot.exe`가 PATH에 있으면 [play.cmd](play.cmd)를 더블클릭해 실행할 수 있습니다.

## 프로젝트 구조

| 위치 | 내용 |
| --- | --- |
| [prologue/](prologue/) | 시작 씬 `player.tscn`, 타이틀, 프롤로그 컷과 공통 재생 코드 |
| [game/](game/) | 플레이 씬 `spring.tscn`, 구간 전환 `opening.gd`, 학년별 코드, 모션과 사운드 |
| [epilouge/](epilouge/) | 엔딩 씬 `ending.tscn`, 회상 컷과 인게임 쿠키 |
| [assets/](assets/README.md) | 배경, 캐릭터, 음원, 디자인 원본과 모션 출처 |
| [tests/](tests/) | 시작 화면, 게임 진행, 쿠키 자동 검사 |
| [docs/](docs/) | [심사표](docs/EVALUATION.jpg), [배경 미리보기](docs/backgrounds.html), [Codex 활용 기록](docs/CODEX_LOG.md) |

[스토리보드](STORYBOARD.md)와 [팀 작업 지침](AGENTS.md)은 루트에 있습니다. 개인 보관용 원본은 Git과 Godot에서 제외한 `local-originals/`에 둡니다.

## 개발 및 검증

- 봄 캠퍼스에서는 2, 3, 4로 배경을 둘러보고 1 또는 Esc로 돌아옵니다.
- [cookie.cmd](cookie.cmd)로 인게임 쿠키를 바로 재생합니다. 문자 확인부터 집을 나설 때까지 자동으로 진행되고, 문 밖에서 흑백 길을 다시 플레이할 수 있습니다.

프로젝트 루트에서 Godot 4.5.1로 실행합니다. 각 검사에 성공하면 `TITLE PASS`, `SPRING PASS`, `COOKIE PASS`가 출력됩니다.

```sh
godot --headless --editor --import --path .
godot --headless --path . --script tests/check_title.gd
godot --headless --path . --script tests/check_spring.gd
godot --headless --path . --script tests/check_cookie.gd
```

</details>
