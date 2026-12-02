extends Node

var game
var bots: Array[Dictionary] = []
var countdown = 3.0
var difficulty = 1
var best = 0.0
var lap_start = 0.0
var last_lap = 0.0
var place = 1
var player_finish = 0.0
var panel: PanelContainer
var results: Label
var clock = 0.0
var refresh = 0.0
var reward_text = ""

func setup(g):
	game = g
	var cfg = ConfigFile.new()
	if cfg.load("user://records.cfg") == OK:
		best = float(cfg.get_value("map_%d" % game.map_id, "best", cfg.get_value("race","best",0.0) if game.map_id == 0 else 0.0))
	for i in range(7):
		var n = Node3D.new()
		game.add_child(n)
		var color = Color.from_hsv(float(i)/7.0,0.8,0.9)
		game.box(n,Vector3.ZERO,Vector3(0.45,0.25,0.85),color)
		for x in [-0.6,0.6]:
			game.box(n,Vector3(x/2,0,0),Vector3(0.7,0.07,0.15),Color.DARK_GRAY)
			for z in [-0.55,0.55]:
				game.box(n,Vector3(x,0,z),Vector3(0.65,0.06,0.65),color)
		bots.append({"node":n,"name":"FPV %02d" % (i+1),"passed":0,"finish":0.0,"start":Vector3((i%3-1)*2.0,5,4+floori(i/3.0)*3),"speed":float(i)*0.7})
	panel = PanelContainer.new()
	game.ui_root.add_child(panel)
	panel.position = Vector2(270,90)
	panel.custom_minimum_size = Vector2(420,340)
	var col = VBoxContainer.new()
	panel.add_child(col)
	results = Label.new()
	col.add_child(results)
	game.add_action(col,"NOVA CORRIDA",game.reset_race)
	panel.hide()

func reset():
	countdown = 3.0
	var cfg = ConfigFile.new()
	cfg.load("user://records.cfg")
	best = float(cfg.get_value("map_%d" % game.map_id,"best",cfg.get_value("race","best",0.0) if game.map_id == 0 else 0.0))
	clock = 0.0
	lap_start = 0.0
	last_lap = 0.0
	player_finish = 0.0
	reward_text = ""
	place = 1
	refresh = 0.0
	panel.hide()
	for i in range(bots.size()):
		var b = bots[i]
		b.passed = 0
		b.finish = 0.0
		b.start = game.spawn + Vector3((i%3-1)*2.0,0,4+floori(i/3.0)*3)
		b.node.position = b.start

func cycle(button: Button):
	difficulty = (difficulty+1)%3
	button.text = ["FÁCIL","NORMAL","DIFÍCIL"][difficulty]
	game.reset_race()

func tick(delta: float) -> bool:
	if countdown > 0.0:
		countdown = maxf(0.0,countdown-delta)
		game.status.text = "LARGADA EM %d" % ceili(countdown) if countdown > 0 else "VAI!"
		return false
	clock += delta
	for b in bots:
		if b.finish > 0.0:
			continue
		var target: Vector3 = game.points[b.passed % game.points.size()]
		var n: Node3D = b.node
		var offset: Vector3 = target-n.position
		var speed: float = [13.0,20.0,27.0][difficulty]+b.speed
		if offset.length() > 0.01:
			n.look_at(target,Vector3.UP)
		n.position = n.position.move_toward(target,speed*delta)
		if n.position.distance_to(target) < 0.01:
			b.passed += 1
			if b.passed == game.points.size()*3:
				b.finish = clock
	refresh += delta
	if refresh >= 0.15:
		refresh = 0.0
		var rows = standings()
		for i in range(rows.size()):
			if rows[i].name == "VOCÊ":
				place = i+1
		if player_finish > 0.0:
			show_results(rows)
	return true

func score(passed: int, pos: Vector3, start: Vector3) -> float:
	if passed >= game.points.size()*3:
		return float(passed)
	var target: Vector3 = game.points[passed % game.points.size()]
	var prev: Vector3 = start if passed == 0 else game.points[(passed-1)%game.points.size()]
	var segment = target-prev
	return passed+clampf((pos-prev).dot(segment)/maxf(segment.length_squared(),0.01),0.0,0.999)

func standings() -> Array:
	var rows = [{"name":"VOCÊ","finish":player_finish,"score":score((game.lap-1)*game.points.size()+game.gate_index,game.drone.position,game.spawn)}]
	for b in bots:
		rows.append({"name":b.name,"finish":b.finish,"score":score(b.passed,b.node.position,b.start)})
	rows.sort_custom(func(a,b):
		if a.finish > 0.0 and b.finish > 0.0:
			return a.finish < b.finish
		if (a.finish > 0.0) != (b.finish > 0.0):
			return a.finish > 0.0
		return a.score > b.score)
	return rows

func lap_completed():
	last_lap = game.elapsed-lap_start
	lap_start = game.elapsed
	if best == 0.0 or last_lap < best:
		best = last_lap
		var cfg = ConfigFile.new()
		cfg.load("user://records.cfg")
		cfg.set_value("map_%d" % game.map_id,"best",best)
		cfg.save("user://records.cfg")

func complete():
	if player_finish > 0.0:
		return
	player_finish = clock
	var rows = standings()
	for i in range(rows.size()):
		if rows[i].name == "VOCÊ":
			reward_text = game.garage.reward(i+1,difficulty)
	show_results(rows)

func show_results(rows: Array):
	var text = "RESULTADOS • %s\n" % ["FÁCIL","NORMAL","DIFÍCIL"][difficulty]
	for i in range(rows.size()):
		var r = rows[i]
		text += "%d. %s  %s\n" % [i+1,r.name,"%.2f s" % r.finish if r.finish > 0 else "EM CORRIDA"]
	text += "\nPÓDIO: "
	for i in range(3):
		text += (rows[i].name if rows[i].finish > 0 else "---")+"  "
	text += "\nMelhor volta: %.2f s" % best
	results.text = text + "\n" + reward_text
	panel.show()
