extends Node
func _ready() -> void:
	await get_tree().process_frame
	var out := []
	for code in (["S2-3", "2-3", "S2-2"] if OS.get_cmdline_user_args().size() > 0 else StageDefs.STAGES.keys()):
		if not StageDefs.is_battle(code):
			continue
		var d := StageDefs.get_def(code)
		var lv: int = d.rec_level
		var levels := {}
		for id in Progression.ROSTER:
			levels[id] = lv
		var w := CombatWorld.new()
		w.auto_process = false
		add_child(w)
		w.setup_stage(levels, 11, d)
		w.leader.controlled = false
		for u in w.party:
			u.auto_skills = true
		var t := 0.0
		while w.state == CombatWorld.State.RUNNING and t < 420.0:
			w.simulate(1.0 / 30.0)
			t += 1.0 / 30.0
		var alive := 0
		for u in w.party:
			if u.alive: alive += 1
		out.append("%s lv%d %s t=%d stars=%d alive=%d enemies_left=%d" % [code, lv, ["RUN","WON","LOST"][w.state], int(t), w.stars_earned(), alive, w.enemies().size()])
		w.queue_free()
		await get_tree().process_frame
	print("\n".join(out))
	get_tree().quit()
