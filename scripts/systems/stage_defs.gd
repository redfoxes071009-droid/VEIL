class_name StageDefs
extends RefCounted
## 메인 스토리 「장막 A」 스테이지 정의 (파트 P1 · 01 · 02, 가로로 이어지는 스토리 맵).
## 이 파일의 STAGES · PARTS · ZONES · MAPS 는 생성기(스테이지 표)에서 만든 값입니다.
## type: main(메인) · sub(서브 의뢰) · record(기록 재생, 전투 없음) / boss: 보스 스테이지
## x: 스토리 맵 위 노드 왼쪽 x, row: 0 아래 줄(메인 · 기록) · 1 위 줄(서브 의뢰)
## unlock: 먼저 끝내야 하는 노드 (기록은 「열람」하면 끝난 것으로 봅니다)
## enemy_mult: 적 HP · 공격력 배율, map: MAPS 번호

const STAGES := {
	"R1-1": {"type": "record", "title_key": "STAGE_R1_1_TITLE", "desc_key": "STAGE_R1_1_DESC", "unlock": [], "x": 351, "row": 0},
	"1-1": {"type": "main", "title_key": "STAGE_1_1_TITLE", "desc_key": "STAGE_1_1_DESC", "unlock": [], "x": 666, "row": 0, "energy": 10, "rec_level": 30, "enemy_mult": 1.0, "reward_mult": 1.0, "map": 0},
	"1-2": {"type": "main", "title_key": "STAGE_1_2_TITLE", "desc_key": "STAGE_1_2_DESC", "unlock": ["1-1"], "x": 981, "row": 0, "energy": 10, "rec_level": 35, "enemy_mult": 1.35, "reward_mult": 1.3, "map": 0, "enemies": [["bite_mutant", 270, 150], ["bite_mutant", 290, 210], ["bite_gunner", 330, 120], ["bite_gunner", 320, 240], ["bite_brute", 470, 110], ["bite_brute", 520, 220], ["bite_gunner", 540, 70]]},
	"R1-2": {"type": "record", "title_key": "STAGE_R1_2_TITLE", "desc_key": "STAGE_R1_2_DESC", "unlock": ["1-2"], "x": 1296, "row": 0},
	"1-3": {"type": "main", "title_key": "STAGE_1_3_TITLE", "desc_key": "STAGE_1_3_DESC", "unlock": ["R1-2"], "x": 1611, "row": 0, "energy": 10, "rec_level": 38, "enemy_mult": 1.45, "reward_mult": 1.4, "map": 1, "enemies": [["bite_mutant", 366, 169], ["bite_mutant", 389, 138], ["bite_gunner", 293, 235], ["bite_gunner", 509, 150], ["bite_brute", 448, 162], ["bite_mutant", 402, 254], ["bite_gunner", 486, 150]]},
	"1-4": {"type": "main", "title_key": "STAGE_1_4_TITLE", "desc_key": "STAGE_1_4_DESC", "unlock": ["1-3"], "x": 1926, "row": 0, "energy": 12, "rec_level": 42, "enemy_mult": 1.6, "reward_mult": 1.5, "map": 2, "enemies": [["bite_mutant", 304, 83], ["bite_mutant", 394, 48], ["mutant_stalker", 298, 174], ["bite_gunner", 341, 88], ["bite_brute", 431, 268], ["bite_brute", 568, 125], ["bite_gunner", 498, 301], ["mutant_stalker", 491, 204]]},
	"1-5": {"type": "main", "title_key": "STAGE_1_5_TITLE", "desc_key": "STAGE_1_5_DESC", "unlock": ["1-4"], "x": 2241, "row": 0, "energy": 15, "rec_level": 45, "enemy_mult": 1.7, "reward_mult": 2.0, "map": 3, "boss": true, "enemies": [["bite_gunner", 260, 209], ["bite_gunner", 386, 118], ["bite_brute", 565, 317], ["boss_retriever", 529, 176]]},
	"R1-3": {"type": "record", "title_key": "STAGE_R1_3_TITLE", "desc_key": "STAGE_R1_3_DESC", "unlock": ["1-5"], "x": 2556, "row": 0},
	"S1-1": {"type": "sub", "title_key": "STAGE_S1_1_TITLE", "desc_key": "STAGE_S1_1_DESC", "unlock": [], "x": 194, "row": 1, "energy": 8, "rec_level": 30, "enemy_mult": 0.85, "reward_mult": 0.8, "map": 0, "enemies": [["bite_mutant", 270, 160], ["bite_mutant", 300, 200], ["bite_mutant", 460, 120], ["bite_gunner", 510, 90]]},
	"S1-2": {"type": "sub", "title_key": "STAGE_S1_2_TITLE", "desc_key": "STAGE_S1_2_DESC", "unlock": [], "x": 1454, "row": 1, "energy": 12, "rec_level": 40, "enemy_mult": 1.6, "reward_mult": 1.6, "map": 0, "enemies": [["bite_gunner", 280, 140], ["bite_gunner", 280, 220], ["bite_brute", 330, 180], ["bite_gunner", 480, 80], ["bite_gunner", 520, 200], ["bite_brute", 470, 130]]},
	"S1-3": {"type": "sub", "title_key": "STAGE_S1_3_TITLE", "desc_key": "STAGE_S1_3_DESC", "unlock": ["S1-2"], "x": 1770, "row": 1, "energy": 15, "rec_level": 50, "enemy_mult": 2.0, "reward_mult": 2.0, "map": 0, "enemies": [["bite_brute", 290, 150], ["bite_brute", 300, 220], ["bite_gunner", 340, 110], ["bite_brute", 470, 110], ["bite_brute", 520, 210], ["bite_gunner", 540, 70], ["bite_gunner", 520, 260]]},
	"R2-1": {"type": "record", "title_key": "STAGE_R2_1_TITLE", "desc_key": "STAGE_R2_1_DESC", "unlock": ["R1-3"], "x": 3186, "row": 0},
	"2-1": {"type": "main", "title_key": "STAGE_2_1_TITLE", "desc_key": "STAGE_2_1_DESC", "unlock": ["R2-1"], "x": 3501, "row": 0, "energy": 12, "rec_level": 46, "enemy_mult": 1.75, "reward_mult": 1.8, "map": 1, "enemies": [["bite_mutant", 365, 137], ["bite_mutant", 378, 188], ["mutant_stalker", 363, 321], ["mutant_stalker", 535, 201], ["bite_gunner", 447, 258], ["bite_brute", 525, 178], ["bite_gunner", 441, 289]]},
	"2-2": {"type": "main", "title_key": "STAGE_2_2_TITLE", "desc_key": "STAGE_2_2_DESC", "unlock": ["2-1"], "x": 3816, "row": 0, "energy": 12, "rec_level": 48, "enemy_mult": 1.85, "reward_mult": 1.9, "map": 2, "enemies": [["bite_sniper", 305, 276], ["bite_sniper", 343, 68], ["bite_gunner", 286, 311], ["bite_mutant", 531, 277], ["bite_mutant", 460, 324], ["bite_brute", 490, 55], ["bite_sniper", 556, 179]]},
	"2-3": {"type": "main", "title_key": "STAGE_2_3_TITLE", "desc_key": "STAGE_2_3_DESC", "unlock": ["2-2"], "x": 4131, "row": 0, "energy": 12, "rec_level": 50, "enemy_mult": 1.95, "reward_mult": 2.0, "map": 0, "enemies": [["bite_shield", 334, 152], ["bite_shield", 265, 84], ["bite_gunner", 285, 322], ["mutant_stalker", 549, 93], ["mutant_stalker", 425, 179], ["bite_gunner", 540, 66], ["bite_brute", 550, 190]]},
	"R2-2": {"type": "record", "title_key": "STAGE_R2_2_TITLE", "desc_key": "STAGE_R2_2_DESC", "unlock": ["2-3"], "x": 4446, "row": 0},
	"2-4": {"type": "main", "title_key": "STAGE_2_4_TITLE", "desc_key": "STAGE_2_4_DESC", "unlock": ["R2-2"], "x": 4761, "row": 0, "energy": 12, "rec_level": 53, "enemy_mult": 2.1, "reward_mult": 2.1, "map": 1, "enemies": [["mutant_stalker", 386, 195], ["mutant_stalker", 372, 305], ["mutant_stalker", 301, 186], ["bite_mutant", 388, 114], ["bite_mutant", 383, 36], ["bite_brute", 566, 313], ["bite_brute", 548, 220], ["bite_gunner", 426, 99]]},
	"2-5": {"type": "main", "title_key": "STAGE_2_5_TITLE", "desc_key": "STAGE_2_5_DESC", "unlock": ["2-4"], "x": 5076, "row": 0, "energy": 14, "rec_level": 56, "enemy_mult": 2.25, "reward_mult": 2.2, "map": 2, "enemies": [["bite_shield", 331, 101], ["bite_sniper", 345, 192], ["bite_sniper", 390, 308], ["bite_gunner", 335, 71], ["bite_brute", 497, 208], ["bite_shield", 488, 141], ["mutant_stalker", 421, 182], ["bite_gunner", 382, 268]]},
	"2-6": {"type": "main", "title_key": "STAGE_2_6_TITLE", "desc_key": "STAGE_2_6_DESC", "unlock": ["2-5"], "x": 5391, "row": 0, "energy": 18, "rec_level": 60, "enemy_mult": 2.4, "reward_mult": 2.8, "map": 3, "boss": true, "enemies": [["mutant_stalker", 282, 79], ["mutant_stalker", 393, 308], ["bite_mutant", 533, 112], ["bite_mutant", 569, 275], ["boss_collapsed", 489, 200]]},
	"S2-1": {"type": "sub", "title_key": "STAGE_S2_1_TITLE", "desc_key": "STAGE_S2_1_DESC", "unlock": ["2-1"], "x": 3659, "row": 1, "energy": 12, "rec_level": 48, "enemy_mult": 1.8, "reward_mult": 1.9, "map": 0, "enemies": [["bite_gunner", 400, 120], ["bite_gunner", 328, 54], ["bite_gunner", 333, 144], ["bite_sniper", 478, 252], ["bite_mutant", 450, 165], ["bite_mutant", 481, 212]]},
	"S2-2": {"type": "sub", "title_key": "STAGE_S2_2_TITLE", "desc_key": "STAGE_S2_2_DESC", "unlock": ["2-3"], "x": 4289, "row": 1, "energy": 14, "rec_level": 54, "enemy_mult": 2.2, "reward_mult": 2.2, "map": 1, "enemies": [["mutant_stalker", 398, 165], ["mutant_stalker", 389, 36], ["mutant_stalker", 265, 199], ["mutant_stalker", 456, 220], ["bite_mutant", 515, 186], ["bite_mutant", 563, 297], ["bite_brute", 477, 238]]},
	"S2-3": {"type": "sub", "title_key": "STAGE_S2_3_TITLE", "desc_key": "STAGE_S2_3_DESC", "unlock": ["S2-2"], "x": 4604, "row": 1, "energy": 16, "rec_level": 60, "enemy_mult": 2.3, "reward_mult": 2.6, "map": 3, "enemies": [["bite_sniper", 346, 45], ["bite_sniper", 260, 34], ["bite_shield", 507, 217], ["bite_gunner", 432, 47], ["boss_needle", 502, 162]]},
	"R3-1": {"type": "record", "title_key": "STAGE_R3_1_TITLE", "desc_key": "STAGE_R3_1_DESC", "unlock": ["2-6"], "x": 6021, "row": 0},
	"3-1": {"type": "main", "title_key": "STAGE_3_1_TITLE", "desc_key": "STAGE_3_1_DESC", "unlock": ["R3-1"], "x": 6336, "row": 0, "energy": 14, "rec_level": 62, "enemy_mult": 2.5, "reward_mult": 2.9, "map": 0, "enemies": [["bite_shield", 332, 72], ["bite_shield", 382, 88], ["bite_gunner", 343, 184], ["bite_gunner", 475, 302], ["bite_sniper", 521, 176], ["bite_brute", 577, 184], ["mutant_stalker", 533, 108]]},
	"3-2": {"type": "main", "title_key": "STAGE_3_2_TITLE", "desc_key": "STAGE_3_2_DESC", "unlock": ["3-1"], "x": 6651, "row": 0, "energy": 14, "rec_level": 65, "enemy_mult": 2.65, "reward_mult": 3.0, "map": 2, "enemies": [["bite_sniper", 352, 70], ["bite_sniper", 328, 55], ["bite_sniper", 286, 166], ["bite_shield", 279, 96], ["bite_gunner", 461, 128], ["bite_gunner", 496, 179], ["bite_brute", 479, 147], ["mutant_stalker", 409, 50]]},
	"3-3": {"type": "main", "title_key": "STAGE_3_3_TITLE", "desc_key": "STAGE_3_3_DESC", "unlock": ["3-2"], "x": 6966, "row": 0, "energy": 14, "rec_level": 68, "enemy_mult": 2.8, "reward_mult": 3.1, "map": 1, "enemies": [["mutant_stalker", 249, 263], ["mutant_stalker", 370, 70], ["mutant_stalker", 382, 229], ["bite_brute", 304, 41], ["bite_brute", 531, 114], ["bite_shield", 401, 191], ["bite_gunner", 438, 315], ["bite_sniper", 570, 48]]},
	"R3-2": {"type": "record", "title_key": "STAGE_R3_2_TITLE", "desc_key": "STAGE_R3_2_DESC", "unlock": ["3-3"], "x": 7281, "row": 0},
	"3-4": {"type": "main", "title_key": "STAGE_3_4_TITLE", "desc_key": "STAGE_3_4_DESC", "unlock": ["R3-2"], "x": 7596, "row": 0, "energy": 16, "rec_level": 72, "enemy_mult": 3.0, "reward_mult": 3.3, "map": 0, "enemies": [["bite_shield", 339, 95], ["bite_shield", 249, 275], ["bite_shield", 253, 54], ["bite_sniper", 285, 98], ["bite_sniper", 404, 125], ["bite_brute", 467, 285], ["bite_brute", 524, 118], ["bite_gunner", 429, 211]]},
	"3-5": {"type": "main", "title_key": "STAGE_3_5_TITLE", "desc_key": "STAGE_3_5_DESC", "unlock": ["3-4"], "x": 7911, "row": 0, "energy": 16, "rec_level": 76, "enemy_mult": 3.2, "reward_mult": 3.5, "map": 2, "enemies": [["bite_brute", 267, 164], ["bite_brute", 316, 90], ["bite_brute", 315, 56], ["bite_shield", 350, 269], ["mutant_stalker", 477, 205], ["mutant_stalker", 421, 86], ["bite_sniper", 441, 319], ["bite_sniper", 460, 241]]},
	"3-6": {"type": "main", "title_key": "STAGE_3_6_TITLE", "desc_key": "STAGE_3_6_DESC", "unlock": ["3-5"], "x": 8226, "row": 0, "energy": 20, "rec_level": 80, "enemy_mult": 3.4, "reward_mult": 4.2, "map": 3, "boss": true, "enemies": [["bite_shield", 241, 311], ["bite_sniper", 399, 152], ["bite_sniper", 402, 244], ["boss_director", 545, 198]]},
	"R3-3": {"type": "record", "title_key": "STAGE_R3_3_TITLE", "desc_key": "STAGE_R3_3_DESC", "unlock": ["3-6"], "x": 8541, "row": 0},
	"S3-1": {"type": "sub", "title_key": "STAGE_S3_1_TITLE", "desc_key": "STAGE_S3_1_DESC", "unlock": ["3-1"], "x": 6494, "row": 1, "energy": 14, "rec_level": 64, "enemy_mult": 2.6, "reward_mult": 3.0, "map": 1, "enemies": [["bite_mutant", 327, 320], ["bite_mutant", 280, 268], ["mutant_stalker", 298, 291], ["mutant_stalker", 390, 223], ["bite_gunner", 574, 108], ["bite_gunner", 388, 327], ["bite_brute", 426, 318]]},
	"S3-2": {"type": "sub", "title_key": "STAGE_S3_2_TITLE", "desc_key": "STAGE_S3_2_DESC", "unlock": ["3-3"], "x": 7124, "row": 1, "energy": 16, "rec_level": 72, "enemy_mult": 3.0, "reward_mult": 3.3, "map": 2, "enemies": [["bite_sniper", 253, 298], ["bite_sniper", 380, 93], ["bite_gunner", 248, 51], ["bite_gunner", 518, 318], ["bite_shield", 452, 281], ["bite_shield", 579, 119], ["bite_brute", 568, 175]]},
	"S3-3": {"type": "sub", "title_key": "STAGE_S3_3_TITLE", "desc_key": "STAGE_S3_3_DESC", "unlock": ["S3-2"], "x": 7439, "row": 1, "energy": 18, "rec_level": 84, "enemy_mult": 3.6, "reward_mult": 4.0, "map": 3, "enemies": [["bite_shield", 382, 127], ["bite_brute", 263, 111], ["bite_brute", 470, 215], ["boss_retriever", 522, 196]]},
}

## 파트 구간 (지도 x 범위): [이름, 시작, 끝]
const PARTS := [["P1", 0, 2811], ["01", 2811, 5646], ["02", 5646, 9056]]

## 지역 구분선: [x, 시각, 지역 이름 키]
const ZONES := [[320, "23:40:00", "STORY_ZONE_RUINS"], [1262, "04:10:00", "STORY_ZONE_ROUTE"], [2189, "05:30:00", "STORY_ZONE_DEPOT"], [2911, "02:00:00", "STORY_ZONE_BOUNDARY"], [4709, "03:20:00", "STORY_ZONE_WARD"], [5339, "04:45:00", "STORY_ZONE_LIFT"], [5746, "??:??:??", "STORY_ZONE_ARCHIVE"], [7544, "--:--:--", "STORY_ZONE_VAULT"]]

const MAP_WIDTH := 9133

## 전투 맵 배치: 장애물 · 단말 · 출구 (640×360)
const MAPS := [{"obstacles": [[180, 40, 40, 90], [180, 230, 40, 90], [360, 140, 50, 30], [500, 250, 60, 30]], "terminal": [430, 80], "exit": [606, 150, 26, 60]}, {"obstacles": [[150, 0, 30, 120], [150, 240, 30, 120], [320, 100, 30, 160], [470, 40, 60, 30], [470, 290, 60, 30]], "terminal": [400, 300], "exit": [606, 40, 26, 60]}, {"obstacles": [[220, 120, 200, 24], [220, 216, 200, 24], [520, 60, 30, 100]], "terminal": [320, 180], "exit": [606, 260, 26, 60]}, {"obstacles": [[140, 60, 40, 40], [140, 260, 40, 40], [300, 150, 40, 60], [460, 60, 40, 40], [460, 260, 40, 40]], "terminal": [560, 180], "exit": [606, 150, 26, 60]}]


static func get_def(code: String) -> Dictionary:
	if STAGES.has(code):
		return STAGES[code]
	return OpsDefs.get_def(code)


static func is_battle(code: String) -> bool:
	return get_def(code).get("type", "") != "record"


static func is_boss(code: String) -> bool:
	return get_def(code).get("boss", false)


static func is_cleared(save: Node, code: String) -> bool:
	if not save.is_loaded():
		return false
	if OpsDefs.is_ops(code):
		return OpsDefs.stars(save, code) > 0
	if is_battle(code):
		return code in save.data.story.cleared
	return code in save.data.story.get("read", [])


static func is_unlocked(save: Node, code: String) -> bool:
	for req in get_def(code).get("unlock", []):
		if not is_cleared(save, req):
			return false
	return true


static func missing_requirements(save: Node, code: String) -> Array:
	var out := []
	for req in get_def(code).get("unlock", []):
		if not is_cleared(save, req):
			out.append(req)
	return out


## 파트 이름 (지도 x 위치 기준).
static func part_at(x: float) -> String:
	for p in PARTS:
		if x >= p[1] and x < p[2]:
			return p[0]
	return PARTS[-1][0]


static func part_of(code: String) -> String:
	return part_at(float(get_def(code).get("x", 0)) + 1.0)


static func part_start(part: String) -> float:
	for p in PARTS:
		if p[0] == part:
			return p[1]
	return 0.0


static func cleared_count(save: Node, part: String = "") -> int:
	var n := 0
	for code in STAGES:
		if is_battle(code) and is_cleared(save, code) and (part == "" or part_of(code) == part):
			n += 1
	return n


static func battle_count(part: String = "") -> int:
	var n := 0
	for code in STAGES:
		if is_battle(code) and (part == "" or part_of(code) == part):
			n += 1
	return n


## 스테이지 별 (0~3). 별 조건: 클리어 · 아무도 쓰러지지 않음 · 제한 시간 안에 클리어
static func stars(save: Node, code: String) -> int:
	if not save.is_loaded():
		return 0
	if OpsDefs.is_ops(code):
		return OpsDefs.stars(save, code)
	if not is_battle(code) or not is_cleared(save, code):
		return 0
	return int(save.data.story.get("stars", {}).get(code, 1))


static func type_key(code: String) -> String:
	if is_boss(code):
		return "STAGE_TYPE_BOSS"
	return {"main": "STAGE_TYPE_MAIN", "sub": "STAGE_TYPE_SUB", "record": "STAGE_TYPE_RECORD", "resource": "OPS_TYPE_RESOURCE", "crisis": "OPS_TYPE_CRISIS"}[get_def(code).type]
