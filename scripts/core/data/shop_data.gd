class_name ShopData
extends Resource
## 가게 규칙의 수치(첫 값). 표지판 확률, 손님, 평판, 검사관, 단골.

@export var grade_names: PackedStringArray = ["흔함", "괜찮음", "귀함", "진귀", "보물", "가보"]
@export var grade_colors: PackedColorArray = [Color(0.6, 0.6, 0.6), Color(0.45, 0.75, 0.45), Color(0.4, 0.6, 0.95), Color(0.7, 0.45, 0.95), Color(0.98, 0.78, 0.3), Color(0.95, 0.35, 0.3)]
## 표지판 확률 1/N(등급 1~5). 0번(흔함)은 나머지.
@export var sign_odds: PackedInt32Array = [0, 3, 7, 20, 80, 400]
## rig(실제 배수)의 범위.
@export var rig_min: float = 0.0
@export var rig_max: float = 1.5

@export_group("하루")
@export var day_length: float = 120.0          ## 초(2026-11-29 사용자 "너무 오래 걸려": 180 → 120)
@export var first_day_length: float = 70.0     ## 첫날만(배우는 날)
@export var start_money: int = 80
@export var start_reputation: float = 50.0     ## 0~100
@export var price_min: int = 1
@export var price_max: int = 10
@export var start_price: int = 3
## 첫날 기계에 든 경품과 창고의 경품(id).
@export var start_stock: PackedStringArray = ["bear_scruffy", "bear_scruffy", "bear_scruffy", "frog_umbrella", "frog_umbrella", "frog_umbrella", "hamster_star", "hamster_star", "bunny_mail", "bunny_mail", "robot_mailbox", "cat_night", "dragon_choco", "heirloom_pen"]
@export var start_owned: PackedStringArray = ["bear_scruffy", "bear_scruffy", "bear_scruffy", "bear_scruffy", "frog_umbrella", "frog_umbrella", "frog_umbrella", "hamster_star", "hamster_star", "bunny_mail", "cat_night", "heirloom_ring", "heirloom_cat"]

@export_group("손님")
@export var arrive_base: float = 0.11          ## 초당 손님(평판 50, 끌림 1, 값 3일 때)
@export var max_customers: int = 6
@export var walk_in_time: float = 2.5          ## 문에서 기계까지
@export var roll_time: float = 0.9             ## 한 번 돌리는 데
@export var budget_min: int = 6
@export var budget_max: int = 30
@export var hope_start: float = 14.0
@export var hope_loss: float = 1.1             ## 꽝(흔함) 한 번에 줄어드는 기대
@export var hope_gain: PackedFloat32Array = [0.0, 1.5, 4.0, 8.0, 14.0, 20.0]
@export var cheat_hope: float = 2.0            ## 실제 확률이 짠 만큼(0~1) 꽝 한 번에 더 줄어드는 기대(손님은 "뭔가 이상하다"를 느낀다)
@export var price_hope: float = 0.25           ## 값 1당 꽝 한 번에 더 줄어드는 기대(비쌀수록 빨리 실망)
@export var lure_per_grade: PackedFloat32Array = [0.6, 0.7, 0.85, 1.0, 1.35, 1.8]   ## 기계에 든 가장 좋은 등급의 끌림
@export var cheap_lure: float = 0.08           ## 값이 start_price보다 1 쌀 때마다 손님 +8%

@export var wait_hope_loss: float = 0.2        ## 빈 기계를 기다리는 동안 초당 줄어드는 기대

@export_group("돈 쓸 곳")
@export var flyer_cost: int = 20               ## 전단지(그날 하루)
@export var flyer_boost: float = 1.4           ## 전단지 돌린 날 손님 배수
@export var auction_names: PackedStringArray = ["골동품상 노 씨", "멋쟁이 수집가", "말 없는 신사", "옆 가게 사장"]
@export var auction_treasure_chance: float = 0.15
@export var auction_treasure_value: int = 140

@export_group("손으로 하는 일")
@export var trash_chance: float = 0.35         ## 경품을 뽑으면 캡슐 껍데기를 떨굴 확률
@export var trash_penalty: float = 0.05        ## 바닥 껍데기 하나마다 손님 −5%(최대 −50%)
@export var coin_chance: float = 0.3           ## 기분 좋게 떠나는 손님이 동전을 흘릴 확률
@export var coin_min: int = 1
@export var coin_max: int = 4
@export var thief_walk: float = 6.0            ## 좀도둑이 문에서 기계까지(이 동안 누르면 잡는다)
@export var thief_reward: int = 12
@export var refill_to: int = 12                ## 기계를 누르면 창고에서 이만큼까지 채운다

@export_group("평판")
@export var rep_happy: float = 2.0             ## 기분 좋게 떠남
@export var rep_angry: float = 3.0             ## 화나서 떠남(속았다고 느낀 몫을 곱한다)
@export var rep_jackpot: float = 5.0           ## 진귀 이상을 뽑으면(구경꾼)
@export var rep_cap: float = 100.0

@export_group("검사관")
@export var inspector_from_day: int = 2
@export var inspector_chance: float = 0.7      ## 하루에 올 확률
@export var inspector_walk: float = 12.0       ## (옛 값, 지금은 손님처럼 걸어 들어온다)
@export var inspector_rolls: int = 3           ## 변장한 검사관이 돌리는 횟수(돌릴 때마다 확률을 본다)
@export var inspector_fine: float = 0.4        ## 걸리면 가진 돈의 몫
@export var inspector_rep: float = 30.0
@export var rig_tolerance: float = 0.95        ## 이보다 낮은 rig(귀함 이상)가 있으면 걸린다
## 확률 조작 2(2026-11-30 사용자: "확률 조작이랑 비슷한 것 더"): 표지판 속이기·모형 경품·인형별 확률
@export var sign_boost_max: float = 2.0        ## 표지판에 적는 확률을 최대 (1 + 이 값)배 좋게
@export var sign_lure: float = 0.25            ## 부풀린 만큼 손님 + (부풀리기 1이면 +25%)
@export var sign_cheat: float = 0.5            ## 부풀린 만큼 손님이 느끼는 "속음"(꽝마다 기대 −, 화남)
@export var sign_tolerance: float = 0.05       ## 이보다 부풀리면 검사관에게 걸린다
@export var decoy_cost_mult: float = 0.3       ## 모형 값 = 인형 값 × 이 몫(최소 1원)
@export var decoy_treasure_cost: int = 40      ## 보물 모형 값
@export var decoy_max: int = 4
@export var weight_max: float = 3.0            ## 인형별 확률(같은 등급 안에서 나올 무게) 최대

@export_group("단골")
@export var regular_chance: float = 0.35       ## 기분 좋게 떠난 손님이 단골이 될 확률
@export var regular_bonus: float = 1.5         ## 단골이 진귀 이상을 뽑으면 평판 배수
@export var fav_hope: float = 4.0              ## 단골이 좋아하는 인형이 기계에 있으면 들어올 때 기대 +
@export var fav_rep: float = 3.0               ## 단골이 좋아하는 인형을 뽑으면 평판 +(그리고 기분 좋게 떠난다)
@export var regular_names: PackedStringArray = ["골목 끝 김 영감", "꼬마 민지", "늘 지각하는 회사원", "은퇴한 선장", "세탁소 아주머니", "수집가 박 씨", "밤 근무 간호사", "자칭 행운아"]

@export_group("손으로 하는 일 2")
## 대박 캡슐 바꿔치기: 진귀 이상이 나오면 이 초 동안 캡슐을 눌러 싼 것으로 바꾼다.
@export var swap_window: float = 1.2
@export var swap_notice: float = 0.25          ## 손님이 눈치챌 확률(평판 −swap_rep)
@export var swap_rep: float = 8.0
@export var swap_hope: float = 8.0             ## 바뀐 손님의 실망
@export var swap_fine: float = 0.5             ## 검사관이 보고 있으면 가진 돈의 몫

@export_group("가게 넓히기와 하루 목표")
@export var expand_names: PackedStringArray = ["골목 뽑기방", "동네 명소", "번화가 가게", "체인 1호점", "뽑기 제국"]
@export var expand_costs: PackedInt32Array = [300, 900, 2400, 6000]   ## 다음 단계로 가는 값
@export var expand_arrive: float = 0.15        ## 단계마다 손님 +
@export var expand_budget: float = 0.12        ## 단계마다 지갑 +
@export var expand_queue: int = 2              ## 단계마다 가게에 들 수 있는 손님 +
@export var goal_base: int = 40                ## 하루 목표 수입: base + per_day × (날 − 1), 단계마다 × (1 + goal_stage)
@export var goal_per_day: int = 15
@export var goal_stage: float = 0.5
@export var goal_bonus: float = 0.3            ## 목표를 넘으면 목표의 이 몫을 보너스로

@export_group("용사 알바와 던전")
@export var hero_from_day: int = 2
@export var hero_chance: float = 0.6           ## 하루에 용사 차림 손님이 올 확률
@export var hero_hire_chance: float = 0.25     ## 그 손님이 일자리를 찾을 확률(누르면 채용)
@export var hero_max: int = 4                  ## 알바 최대(용사와 광부를 합쳐)
@export var hero_wage: int = 6                 ## 하루 품삯(하루가 끝날 때)
@export var hero_roll_cost: int = 5            ## 알바에게 캡슐을 뽑게 하는 값(가게 기계에서 뽑는다)
@export var hero_rolls_per_day: int = 3
@export var pet_power: PackedInt32Array = [0, 1, 2, 3, 5, 8]   ## 펫(가장 좋은 캡슐) 등급마다 힘 +
@export var hero_names: PackedStringArray = ["견습 용사 루카", "방패 든 미라", "늦잠 기사 도윤", "떠돌이 검사 하나", "초보 마법사 테오", "활 쏘는 세린"]
@export var miner_chance: float = 0.5          ## 하루에 광부 차림 손님이 올 확률(채용 확률은 hero_hire_chance)
@export var miner_names: PackedStringArray = ["곡괭이 든 박 씨", "헤드램프 순이", "땀 흘리는 곰돌", "말 없는 석구"]
