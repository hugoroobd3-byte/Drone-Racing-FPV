extends Control

var game
var ink = Color("e3f8ff")
var accent = Color("58f5dd")

func label_at(at: Vector2, value: String, font_size: int = 16, color: Color = Color("e3f8ff")):
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func map_point(p: Vector3, origin: Vector2) -> Vector2:
	return origin + Vector2(p.x+25,p.z+100)*0.85

func _draw():
	if not is_instance_valid(game) or not is_instance_valid(game.drone):
		return
	var w = size.x
	var h = size.y
	var center = size/2
	var speed = game.drone.velocity.length()*3.6
	draw_rect(Rect2(8,8,220,80),Color(0.02,0.07,0.12,0.65))
	label_at(Vector2(18,29),"EXPLORAÇÃO LIVRE" if game.free_flight else "VOLTA %d/3  |  PORTAL %d/6" % [mini(game.lap,3),game.gate_index+1])
	label_at(Vector2(18,51),"%07.2f s  |  %s" % [game.elapsed,["ANGLE","ACRO","HORIZON"][game.flight_mode]])
	draw_rect(Rect2(w-205,8,197,72),Color(0.02,0.07,0.12,0.65))
	label_at(Vector2(w-195,28),"ALT %.1f m  |  %d FPS" % [game.drone.position.y,Engine.get_frames_per_second()])
	label_at(Vector2(w-195,49),"BAT %d%%  DANO %d%%" % [int(game.battery),int(game.damage)])
	label_at(Vector2(w-195,69),game.sensor_button.text,14,accent)
	label_at(Vector2(18,74),game.world.map_names[game.map_id] if game.free_flight else "POS %d/8 | REC %.2f" % [game.race.place,game.race.best],14,accent)
	var origin = Vector2(w-157,96)
	draw_rect(Rect2(origin-Vector2(8,8),Vector2(149,128)),Color(0.02,0.07,0.12,0.65))
	for i in range(game.points.size()):
		var a = map_point(game.points[i],origin)
		var b = map_point(game.points[(i+1)%game.points.size()],origin)
		draw_line(a,b,ink,1.5,true)
		draw_circle(a,4,accent if i == game.gate_index else ink)
	for bot in ([] if game.free_flight else game.race.bots):
		draw_circle(map_point(bot.node.position,origin).clamp(origin,origin+Vector2(132,112)),2,Color.WHITE)
	var marker = map_point(game.drone.position,origin).clamp(origin,origin+Vector2(132,112))
	var forward = Vector2(-sin(game.yaw),-cos(game.yaw))
	draw_line(marker,marker+forward*12,accent,2,true)
	draw_circle(marker,4,Color.ORANGE)
	var offset = clampf(game.pitch*55,-60,60)
	var horizon = center+Vector2(0,offset)
	var axis = Vector2.RIGHT.rotated(-game.roll)
	for side in [-1,1]:
		draw_line(horizon+axis*18*side,horizon+axis*75*side,ink,1.5,true)
	draw_circle(center,3,accent,false,1.5,true)
	if not game.free_flight:
		var target: Vector3 = game.points[game.gate_index]-game.drone.position
		var bearing = wrapf(atan2(-target.x,-target.z)-game.yaw,-PI,PI)
		var arrow = Vector2.UP.rotated(-bearing)
		var tip = Vector2(w/2,105)
		draw_colored_polygon(PackedVector2Array([tip+arrow*13,tip+arrow.rotated(2.5)*9,tip+arrow.rotated(-2.5)*9]),accent)
		label_at(Vector2(w/2-42,138),"%.0f m" % target.length(),16,accent)
	label_at(Vector2(w/2-42,h-62),"%03d" % int(speed),38)
	label_at(Vector2(w/2-23,h-40),"KM/H",14,accent)
	for i in range(game.pads.size()):
		var pad: Control = game.pads[i]
		label_at(pad.position+Vector2(0,-7),"ALT / GIRO" if i==0 else "AVANÇO / LADO",13)
