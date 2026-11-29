# CLAUDE.md

Godot 4.6 모바일 게임 「뽑기방」(가제). 기획과 계획은 [docs/GDD.md](docs/GDD.md). 「검의 언덕」(Razer-rgxx/chongseong, geom-hill)과 같은 사람이 만든다.

## 작업 방식
- docs/GDD.md "3. 앞으로의 계획"을 위에서부터 하루치씩 한다. 마치면 `- [x]`로 바꾸고 "1. 지금까지 한 일"에 한 줄 적고 커밋한다.
- 사용자는 Godot 4.6과 GDScript를 쓰는 1인 개발자(학생)다. 답은 한국어로 짧게. 만든 것, 폰·PC에서 볼 것, 남은 구멍 순서로.
- 기획에 없는 시스템은 새로 만들지 않는다. 애매하면 가장 단순하게 하고 GDD에 적는다.

## 기술 규칙
- 타입을 붙인 GDScript만 쓴다.
- 게임 규칙은 `scripts/core/`의 노드 없는 RefCounted(`ShopRules`가 중심)에 두고 화면은 신호와 상태를 받아 그린다. 고정 틱 30Hz, 랜덤은 시드 있는 `ShopRules.rng` 하나(전역 randf 금지), `state_hash()`로 결정성을 테스트한다. 꾸밈 랜덤은 화면 쪽에 따로.
- 수치는 코드에 박지 않는다: `data/shop.tres`(ShopData), `data/prizes/*.tres`(PrizeData).
- 테스트는 `tests/run_all.gd`(애드온 없이 `extends SceneTree`): `godot --headless --path . -s tests/run_all.gd`.
- **2D 픽셀**: 화면 360 × 640(stretch viewport, 정수배, 가까운 이웃 필터), 호환 렌더러. 픽셀이 어긋나지 않게 좌표는 정수로 그린다. 자리는 `ShopLayout`.
- 글꼴은 갈무리(`assets/fonts/`, OFL, 안티앨리어싱 끔). 크기는 12 또는 24(Galmuri11), 15(Galmuri14)만 쓴다.
- 화면 손맛·UI는 `templates/`(Tpl…)를 먼저 쓴다(3D용 것은 쓰지 않는다). `scenes/baseplate.tscn`은 처음 받은 3D 시작 판(게임에서는 안 쓴다).
- 종소리·올라가는 삐 소리 금지, 큰 연출 위에 글자 금지, AI 생성 에셋 금지. **예외(2026-11-29 사용자): 배경음악 `assets/music/hollow_sky.ogg`(사용자가 AI로 만든 곡) 하나만.** 에셋을 넣으면 `CREDITS.md`에 적는다.
