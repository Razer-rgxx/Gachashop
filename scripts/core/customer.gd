class_name Customer
extends RefCounted
## 손님 한 명(규칙 상태). 화면은 id로 찾아 그린다.

enum State { WALK_IN, ROLLING, LEAVING, GONE, WAITING }   ## WAITING: 빈 기계를 기다리며 줄에 선다
enum Kind { GUEST, REGULAR, INSPECTOR, THIEF }

var id: int = 0
var kind: int = Kind.GUEST
var state: int = State.WALK_IN
var t: float = 0.0          ## 지금 상태에서 흐른 초
var budget: int = 0         ## 남은 돈(돌린 수만큼 준다)
var hope: float = 0.0
var rolls: int = 0
var best: int = -1          ## 이번에 뽑은 가장 좋은 등급
var got: Array[StringName] = []
var cheated: float = 0.0    ## 꽝마다 쌓는 "속은 느낌"(실제가 표지판보다 짠 몫)
var mood: int = 0           ## 떠날 때: 1 기분 좋음, -1 화남, 0 그저 그럼
var regular_name: String = ""
var machine: int = -1
var vip: bool = false        ## 유명인(사건)
var soothed: bool = false    ## 사탕을 받았다(손님마다 한 번)       ## 돌리는 기계 번호(없으면 -1)
var nudged: bool = false     ## 이번 돌림에 손잡이를 눌러 봤다
var pending: StringName = &""   ## 바꿔치기를 기다리는 대박 캡슐
var pending_t: float = 0.0
