extends RefCounted

const ROOM_SIZE := 8.0
const MAP_ORIGIN := Vector2i(-3, -4)
const WIDE_OPENING := 3.9

const ROOMS := {
	Vector2i(-1, 0): "A0  到货廊",
	Vector2i(0, 0): "S0  交接控制室",
	Vector2i(1, 0): "C0  发货廊",
	Vector2i(-3, -1): "W1  工具库",
	Vector2i(-2, -1): "A1  收货月台",
	Vector2i(-1, -1): "A2  卸货区",
	Vector2i(0, -1): "B1  分拣缓冲区",
	Vector2i(1, -1): "C1  空托盘库",
	Vector2i(2, -1): "C2  检修通道",
	Vector2i(3, -1): "E1  电气间",
	Vector2i(-3, -2): "W2  维修车间",
	Vector2i(-2, -2): "A3  备件库",
	Vector2i(-1, -2): "A4  高架仓南",
	Vector2i(0, -2): "B2  主分拣线",
	Vector2i(1, -2): "C3  复核台",
	Vector2i(2, -2): "C4  冷库前室",
	Vector2i(3, -2): "E2  制冷机房",
	Vector2i(-3, -3): "W3  管线廊",
	Vector2i(-2, -3): "A5  旧包装间",
	Vector2i(-1, -3): "A6  高架仓北",
	Vector2i(0, -3): "B3  横向通廊",
	Vector2i(1, -3): "C5  低温通道",
	Vector2i(2, -3): "C6  冷藏货架区",
	Vector2i(3, -3): "E3  保温走廊",
	Vector2i(-2, -4): "N1  品控留样室",
	Vector2i(-1, -4): "N2  北侧回廊",
	Vector2i(0, -4): "N3  备用配电廊",
	Vector2i(1, -4): "N4  北侧缓冲间",
	Vector2i(2, -4): "N5  冷藏库",
}

# Width of each connection, indexed by the cell to its west or north.
const EAST_DOORS := {
	Vector2i(-1, 0): 1.72, Vector2i(0, 0): 1.72,
	Vector2i(-3, -1): 1.45, Vector2i(-2, -1): 4.5, Vector2i(-1, -1): 1.85,
	Vector2i(1, -1): 1.65, Vector2i(2, -1): 1.55,
	Vector2i(-3, -2): 1.60, Vector2i(-2, -2): 1.74, Vector2i(-1, -2): 5.5,
	Vector2i(0, -2): 5.5, Vector2i(1, -2): 1.85,
	Vector2i(-3, -3): 1.60, Vector2i(-1, -3): 1.85, Vector2i(0, -3): 1.85,
	Vector2i(1, -3): 1.72, Vector2i(2, -3): 1.60,
	Vector2i(-2, -4): 1.60, Vector2i(-1, -4): 1.72, Vector2i(0, -4): 1.55,
}
const SOUTH_DOORS := {
	Vector2i(-1, -1): 1.75, Vector2i(1, -1): 1.72,
	Vector2i(-2, -2): 1.85, Vector2i(-1, -2): 1.75, Vector2i(0, -2): 5.3,
	Vector2i(1, -2): 1.85, Vector2i(3, -2): 1.55,
	Vector2i(-3, -3): 1.60, Vector2i(-1, -3): 6.4, Vector2i(0, -3): 1.85,
	Vector2i(2, -3): 1.80, Vector2i(3, -3): 1.60,
	Vector2i(-2, -4): 1.65, Vector2i(-1, -4): 1.75,
	Vector2i(1, -4): 1.72, Vector2i(2, -4): 1.80,
}

const CAMERAS: Array[Vector2i] = [
	Vector2i(-2, -1), Vector2i(-1, -2), Vector2i(0, -2),
	Vector2i(2, -2), Vector2i(-2, -4), Vector2i(2, -4),
]

static func center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * ROOM_SIZE, 0.0, cell.y * ROOM_SIZE)


static func sector(cell: Vector2i) -> Color:
	if cell == Vector2i.ZERO:
		return Color("#64beb2")
	if cell.x <= -2:
		return Color("#c79c57")
	if cell.x >= 1:
		return Color("#6baacf")
	return Color("#9daea4")
