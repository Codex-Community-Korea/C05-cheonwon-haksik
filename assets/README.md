# 게임 리소스

| 폴더 | 용도 |
| --- | --- |
| [fonts/](fonts/) | 시작 화면용 고운바탕 Bold와 고운돋움, 각 글꼴의 OFL 라이선스 |
| [audio/](audio/) | 배경 음악과 효과음 |
| [backgrounds/](backgrounds/) | 게임과 브라우저 미리보기에서 사용하는 배경과 전경 레이어 |
| [characters/](characters/) | 캐릭터 스프라이트, 과잠 파츠와 관절 모션 데이터 |
| [design/backgrounds/](design/backgrounds/) | 배경 콘셉트와 참고 이미지 |
| [design/characters/](design/characters/) | 캐릭터 디자인 원본과 참고 이미지 |

`design/`은 Godot에서 자동으로 가져오지 않는다. 게임에 사용할 이미지는 용도에 맞게 가공해 위의 실행용 폴더에 저장한다.

[주인공 크림슨 과잠 옆모습](design/characters/hero-crimson-jacket-side.png)
Codex로 주인공 원본을 대기 자세에 적용하고 같은 디자인의 12개 동작을 제작했다. Godot에서 점프, 병과 상자 밀기, 거울 반사와 도착을 검증했다.
Codex로 친구를 주인공과 키가 비슷한 남학생 실루엣으로 교체했다. Godot에서 손 인사, 걷기, 퍼즐 진행, 도착 장면을 확인했다.

## 주인공 모션

Codex로 원본에서 팔에 가려진 과잠 옆면을 보완하고 몸통과 위팔, 아래팔을 `characters/jacket.png`에 분리했다. 모든 자세에서 같은 몸통을 사용하며 후드는 `hero-idle.png`에서 가져온다. 정지, 걷기, 조깅, 점프, 인사, 밀기를 같은 배율의 Godot 화면으로 비교했다.

[Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) Standard 무료판을 사용했다. [배포본](https://github.com/J-Ponzo/gltf-universal-animation-library/tree/main/glTF)의 라이선스는 [CC0 1.0](https://github.com/J-Ponzo/gltf-universal-animation-library/blob/main/LICENSE)이다.

Godot용 glTF에서 Idle_Loop, Walk_Loop, Jog_Fwd_Loop, Push_Loop, Jump_Start, Jump_Loop, Jump_Land를 초당 24회 샘플링했다. 뼈의 계층 변환을 적용하고 Z와 Y 좌표를 센티미터로 저장한 파일이 `characters/motion_data.gd`다. [`motion.gd`](../game/motion.gd)가 프레임 사이를 보간하고 이동 거리와 발 디딤을 맞춘다. 밀기 동작의 손 위치는 [`spring.gd`](../game/spring.gd)에서 물체 너비에 맞춘다.
