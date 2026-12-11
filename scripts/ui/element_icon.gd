class_name ElementIcon
extends Control
## 속성 아이콘 (파티 편성 PSD와 같은 모양): 어두운 원 + 속성색 테두리 + 기호
## 공허 VOID: V · 전도 CONDUCT: 번개 · 광휘 RADIANCE: 네 갈래 별

const COLORS := {CharacterData.Element.VOID: Color("#9D7BFF"), CharacterData.Element.CONDUCT: Color("#29C4E8"), CharacterData.Element.RADIANCE: Color("#F5C518")}

var element: int = 0


static func make(el: int, sz: float = 40.0) -> ElementIcon:
	var e := ElementIcon.new()
	e.element = el
	e.custom_minimum_size = Vector2(sz, sz)
	e.size = Vector2(sz, sz)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	var col: Color = COLORS.get(element, Color.WHITE)
	draw_circle(c, r, Color(0.05, 0.06, 0.08, 0.92))
	draw_arc(c, r - 1.5, 0, TAU, 40, col, 2.5, true)
	var k := r * 0.5
	match element:
		CharacterData.Element.VOID:
			draw_polyline(PackedVector2Array([c + Vector2(-k, -k * 0.8), c + Vector2(0, k), c + Vector2(k, -k * 0.8)]), col, r * 0.18, true)
		CharacterData.Element.CONDUCT:
			draw_colored_polygon(PackedVector2Array([c + Vector2(k * 0.2, -k * 1.1), c + Vector2(-k * 0.7, k * 0.15), c + Vector2(-k * 0.05, k * 0.15),
				c + Vector2(-k * 0.3, k * 1.1), c + Vector2(k * 0.7, -k * 0.2), c + Vector2(k * 0.05, -k * 0.2)]), col)
		_:
			var pts := PackedVector2Array()
			for i in 8:
				var a := TAU * i / 8.0 - PI / 2
				var rr := k * 1.1 if i % 2 == 0 else k * 0.32
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			draw_colored_polygon(pts, col)
