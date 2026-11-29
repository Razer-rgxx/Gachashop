# Mobile Baseplate (Godot 4.6)

새 모바일 게임을 시작하는 판. 로블록스 Baseplate처럼 회색 격자 바닥 위에서 바로 걷고 때려 볼 수 있다.

- 세로 화면 720×1280(늘어나는 비율), Mobile 렌더러(웹은 호환 렌더러), 마우스로 터치 흉내(PC 시험).
- `scenes/baseplate.tscn`(`scripts/baseplate.gd`): 512m 격자 바닥(`grid_floor.gdshader`), 해·하늘, 시작 자리, 오를 상자, 튀는 통·상자·항아리.
- 조작: 왼쪽 아래 절반 어디든 누르면 생기는 조이스틱(`TouchStick`, PC는 WASD), 오른쪽 위 끌어 둘러보기(`FollowCamera`), 공격·점프 버튼(`TouchButton`, PC는 J·Space).
- 주인공 `Player`(CharacterBody3D, 수치는 @export).
- `templates/`: 「검의 언덕」에서 가져온 템플릿 20개(templates/README.md). 공격하면 물건 튀기·타격 빛·카메라 흔들기/조임·멈춤 프레임·연쇄 숫자가 이미 이어져 있다.
- 확인: `godot --headless --path . -s templates/tests/run_templates.gd`
