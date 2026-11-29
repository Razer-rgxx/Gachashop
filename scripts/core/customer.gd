class_name Customer
extends RefCounted
## 손님 한 명(규칙 상태). 화면은 id로 찾아 그린다.

enum State { WALK_IN, ROLLING, LEAVING, GONE, WAITING }   ## WAITING: 빈 기계를 기다리며 줄에 선다
enum Kind { GUEST, REGULAR, INSPECTOR, THIEF, HERO, MINER }   ## HERO 용사 차림, MINER 광부 차림(가끔 일자리를 찾는다)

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
var hireable: bool = false   ## 용사 차림 손님이 일자리를 찾는다(누르면 채용)
var pending: StringName = &""   ## 바꿔치기를 기다리는 대박 캡슐
var pending_t: float = 0.0
