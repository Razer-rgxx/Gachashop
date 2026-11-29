class_name ShopLayout
extends RefCounted
## 가게 안 자리(월드 m). 문은 아래(+z), 기계는 위 가운데, 카운터는 오른쪽.

const ROOM: Vector2 = Vector2(8.0, 10.0)        ## 가로 × 세로(m)
const DOOR: Vector3 = Vector3(0.0, 0.0, 5.4)
const MACHINE: Vector3 = Vector3(0.0, 0.0, -3.0)
const COUNTER: Vector3 = Vector3(2.8, 0.0, -1.0)
## 기계 앞 줄 자리(앞에서부터). 손님이 더 많으면 마지막 자리 둘레에 선다.
const QUEUE: Array[Vector3] = [Vector3(0.0, 0, -1.6), Vector3(-1.1, 0, -0.9), Vector3(1.1, 0, -0.6), Vector3(-1.6, 0, 0.4), Vector3(0.4, 0, 0.8), Vector3(-0.6, 0, 1.8)]
const SIGN: Vector3 = Vector3(-2.6, 1.6, -4.85)
