class_name EnemyDefs
extends RefCounted
## BITE 적 정의. BITE: 변이를 이용한 생체실험으로 군사 무기를 개발하는 적대 집단 (11/8 확정).
## 수치는 아군 시작 레벨 30 기준. 공격력은 자동 전투 시뮬레이션(권장 레벨에서 승리)에 맞춰 조정했습니다.

const DEFS := {
	&"bite_mutant": {
		"name_key": "ENEMY_MUTANT", "element": 0, "hp": 9000.0, "atk": 143.0, "def": 300.0,
		"speed": 52.0, "range": 12.0, "interval": 1.0, "radius": 6.0, "color": Color("#C0392B"),
		"style": "melee",
	},
	&"bite_gunner": {
		"name_key": "ENEMY_GUNNER", "element": 1, "hp": 6000.0, "atk": 176.0, "def": 200.0,
		"speed": 44.0, "range": 90.0, "interval": 1.6, "radius": 5.0, "color": Color("#E67E22"),
		"style": "ranged", "keep_distance": 70.0,
	},
	&"bite_brute": {
		"name_key": "ENEMY_BRUTE", "cores": 1, "element": 0, "hp": 30000.0, "atk": 247.5, "def": 800.0,
		"speed": 36.0, "range": 16.0, "interval": 1.6, "radius": 9.0, "color": Color("#8E1B4D"),
		"style": "melee",
	},
	&"bite_sniper": {
		"name_key": "ENEMY_SNIPER", "element": 1, "hp": 5200.0, "atk": 236.5, "def": 180.0,
		"speed": 38.0, "range": 140.0, "interval": 2.4, "radius": 5.0, "color": Color("#F1C40F"),
		"style": "ranged", "keep_distance": 115.0,
	},
	&"bite_shield": {
		"name_key": "ENEMY_SHIELD", "cores": 2, "element": 2, "hp": 24000.0, "atk": 137.5, "def": 1500.0,
		"speed": 30.0, "range": 14.0, "interval": 1.4, "radius": 8.0, "color": Color("#5D6D7E"),
		"style": "melee",
	},
	&"mutant_stalker": {
		"name_key": "ENEMY_STALKER", "element": 0, "hp": 7200.0, "atk": 165.0, "def": 250.0,
		"speed": 78.0, "range": 12.0, "interval": 0.8, "radius": 6.0, "color": Color("#9B59B6"),
		"style": "melee",
	},
	# ---- 보스 (HUD 상단 체력 막대 · 광역기 slam)
	&"boss_retriever": {
		"name_key": "ENEMY_BOSS_RETRIEVER", "cores": 3, "element": 1, "hp": 110000.0, "atk": 308.0, "def": 900.0,
		"speed": 40.0, "range": 18.0, "interval": 1.3, "radius": 12.0, "color": Color("#B03A2E"),
		"style": "melee", "boss": true,
		"slam": {"interval": 7.0, "windup": 1.1, "radius": 42.0, "mult": 2.2},
	},
	&"boss_collapsed": {
		"name_key": "ENEMY_BOSS_COLLAPSED", "cores": 3, "element": 0, "hp": 180000.0, "atk": 352.0, "def": 700.0,
		"speed": 46.0, "range": 20.0, "interval": 1.1, "radius": 14.0, "color": Color("#6C3483"),
		"style": "melee", "boss": true,
		"slam": {"interval": 6.0, "windup": 1.0, "radius": 50.0, "mult": 2.4},
	},
	&"boss_needle": {
		"name_key": "ENEMY_BOSS_NEEDLE", "cores": 2, "element": 1, "hp": 72000.0, "atk": 341.0, "def": 400.0,
		"speed": 40.0, "range": 160.0, "interval": 2.0, "radius": 10.0, "color": Color("#D4AC0D"),
		"style": "ranged", "keep_distance": 130.0, "boss": true,
		"slam": {"interval": 8.0, "windup": 1.4, "radius": 34.0, "mult": 2.6, "ranged": true},
	},
	&"boss_director": {
		"name_key": "ENEMY_BOSS_DIRECTOR", "cores": 3, "element": 2, "hp": 240000.0, "atk": 330.0, "def": 1000.0,
		"speed": 36.0, "range": 110.0, "interval": 1.5, "radius": 12.0, "color": Color("#1F618D"),
		"style": "ranged", "keep_distance": 90.0, "boss": true,
		"slam": {"interval": 6.5, "windup": 1.2, "radius": 46.0, "mult": 2.3, "ranged": true},
	},
}


static func get_def(kind: StringName) -> Dictionary:
	return DEFS[kind]
