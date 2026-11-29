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
- 화면 손맛·UI는 `templates/`(Tpl…, templates/README.md)를 먼저 쓴다. 조이스틱·버튼·격자 바닥은 `scripts/`의 베이스플레이트 것.
- 세로 720×1280, Mobile 렌더러(웹은 호환). 종소리·올라가는 삐 소리 금지, 큰 연출 위에 글자 금지, AI 생성 에셋 금지.
