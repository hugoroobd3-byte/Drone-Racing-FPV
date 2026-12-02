extends Node

var game
var map_names = ["Cidade", "Montanhas", "Industrial"]
var weather = 0
var time_mode = 0
var hour = 12.0
var wind = Vector3.ZERO
var windows: Array[Node3D] = []
var rain: GPUParticles3D
var audio: AudioStreamPlayer
var noise = 0.0
var saved_difficulty = 1
var refresh = 0.0
var rng = RandomNumberGenerator.new()

func load_settings():
	var c = ConfigFile.new()
	if c.load("user://settings.cfg") != OK:
		return
	game.map_id = clampi(int(c.get_value("world","map",0)),0,2)
	game.free_flight = bool(c.get_value("world","free",false))
	weather = clampi(int(c.get_value("world","weather",0)),0,3)
	time_mode = clampi(int(c.get_value("world","time",0)),0,2)
	game.quality = clampi(int(c.get_value("flight","quality",0)),0,1)
	game.flight_mode = clampi(int(c.get_value("flight","mode",0)),0,2)
	game.sensitivity = clampf(float(c.get_value("flight","sensitivity",1.0)),0.6,1.4)
	game.stick_scale = clampf(float(c.get_value("flight","scale",1.0)),0.7,1.25)
	game.stick_alpha = clampf(float(c.get_value("flight","alpha",0.55)),0.15,0.85)
	game.swap_sticks = bool(c.get_value("flight","swap",false))
	game.invert_sensor = bool(c.get_value("flight","invert",false))
	game.third_person = bool(c.get_value("flight","camera",false))
	saved_difficulty = clampi(int(c.get_value("flight","difficulty",1)),0,2)

func save_settings():
	var c = ConfigFile.new()
	for k in {"map":game.map_id,"free":game.free_flight,"weather":weather,"time":time_mode}:
		c.set_value("world",k,{"map":game.map_id,"free":game.free_flight,"weather":weather,"time":time_mode}[k])
	var values = {"quality":game.quality,"mode":game.flight_mode,"sensitivity":game.sensitivity,"scale":game.stick_scale,"alpha":game.stick_alpha,"swap":game.swap_sticks,"invert":game.invert_sensor,"camera":game.third_person,"difficulty":game.race.difficulty}
	for k in values:
		c.set_value("flight",k,values[k])
	c.save("user://settings.cfg")

func add_controls(column: Control):
	var row = HBoxContainer.new()
	column.add_child(row)
	var maps = OptionButton.new()
	row.add_child(maps)
	for n in map_names:
		maps.add_item(n)
	maps.select(game.map_id)
	maps.item_selected.connect(func(i): game.map_id = i; build(); game.reset_race(); save_settings())
	var mode = OptionButton.new()
	row.add_child(mode)
	mode.add_item("Corrida")
	mode.add_item("Exploração")
	mode.select(int(game.free_flight))
	mode.item_selected.connect(func(i): game.free_flight = i == 1; game.reset_race(); save_settings())
	var climate = OptionButton.new()
	row.add_child(climate)
	for n in ["Limpo","Chuva","Neblina","Vento"]:
		climate.add_item(n)
	climate.select(weather)
	climate.item_selected.connect(func(i): weather = i; update_weather(); save_settings())
	var time = OptionButton.new()
	row.add_child(time)
	for n in ["Ciclo","Dia","Noite"]:
		time.add_item(n)
	time.select(time_mode)
	time.item_selected.connect(func(i): time_mode = i; save_settings())

func build():
	if is_instance_valid(game.world_root):
		game.remove_child(game.world_root)
		game.world_root.queue_free()
	game.gates.clear()
	game.traffic.clear()
	game.detail_nodes.clear()
	windows.clear()
	game.world_root = Node3D.new()
	game.add_child(game.world_root)
	game.box(game.world_root,Vector3(25,-1,-30),Vector3(240,2,240),Color("53694c"),true)
	game.points = [Vector3(0,5,-30),Vector3(0,7,-75),Vector3(45,8,-75),Vector3(65,5,-30),Vector3(35,6,15),Vector3(0,5,15)]
	if game.map_id == 0:
		game.build_city()
	elif game.map_id == 1:
		forest()
	else:
		industrial()
	for i in range(game.points.size()):
		var g = Node3D.new()
		game.world_root.add_child(g)
		g.position = game.points[i]
		var prev: Vector3 = game.spawn if i == 0 else game.points[i-1]
		g.look_at(Vector3(prev.x,g.position.y,prev.z),Vector3.UP)
		game.gates.append(g)
		for x in [-4.0,4.0]:
			game.box(g,Vector3(x,0,0),Vector3(0.35,8,0.35),Color.CYAN,false,true)
		for y in [-4.0,4.0]:
			game.box(g,Vector3(0,y,0),Vector3(8,0.35,0.35),Color.CYAN,false,true)
	make_rain()
	apply_quality()
	update_weather()
	if not is_instance_valid(audio):
		audio = AudioStreamPlayer.new()
		var stream = AudioStreamGenerator.new()
		stream.mix_rate = 16000
		stream.buffer_length = 0.2
		audio.stream = stream
		audio.volume_db = -25
		add_child(audio)
		audio.play()

func forest():
	rng.seed = 92
	for x in [-65,100]:
		for z in [-105,-55,0,45]:
			var h = rng.randf_range(20,43)
			var hill = game.cylinder(game.world_root,Vector3(x,h/2,z),18,h,Color("63745d"))
			(hill.mesh as CylinderMesh).top_radius = 1.0
			var body = StaticBody3D.new()
			hill.add_child(body)
			var c = CollisionShape3D.new()
			var shape = CylinderShape3D.new()
			shape.radius = 18
			shape.height = h
			c.shape = shape
			body.add_child(c)
	for i in range(55):
		var x = rng.randf_range(-48,-15) if i%2 == 0 else rng.randf_range(82,94)
		var z = rng.randf_range(-110,55)
		game.box(game.world_root,Vector3(x,1.5,z),Vector3(0.4,3,0.4),Color("795338"),true)
		var crown = game.cylinder(game.world_root,Vector3(x,4,z),2.0,4.0,Color("356344"))
		(crown.mesh as CylinderMesh).top_radius = 0.05

func industrial():
	for x in [-35,90]:
		for z in [-85,-35,15]:
			game.box(game.world_root,Vector3(x,6,z),Vector3(24,12,28),Color("78818a"),true)
			game.box(game.world_root,Vector3(x,12.3,z),Vector3(25,0.6,29),Color("414b54"))
	for z in range(-95,50,12):
		game.box(game.world_root,Vector3(-13,1.4,z),Vector3(5,2.8,8),Color("a65b39"),true)
		game.box(game.world_root,Vector3(79,1.4,z),Vector3(5,2.8,8),Color("365c79"),true)
	for x in [20,52]:
		game.box(game.world_root,Vector3(x,8,-48),Vector3(2,16,2),Color("c9a344"),true)
		game.box(game.world_root,Vector3(x,16,-48),Vector3(18,1,2),Color("c9a344"),true)

func make_rain():
	rain = GPUParticles3D.new()
	game.world_root.add_child(rain)
	rain.amount = 180
	rain.lifetime = 0.7
	var mat = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(14,1,14)
	mat.direction = Vector3(0,-1,0)
	mat.spread = 5
	mat.initial_velocity_min = 18
	mat.initial_velocity_max = 24
	rain.process_material = mat
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.025,0.55,0.025)
	var surface = StandardMaterial3D.new()
	surface.albedo_color = Color("a8c7de")
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = surface
	rain.draw_pass_1 = mesh

func apply_quality():
	game.sun.shadow_enabled = game.quality == 1
	for n in game.detail_nodes:
		n.visible = game.quality == 1

func update_weather():
	wind = Vector3(2.2,0,0.7) if weather == 3 else (Vector3(0.7,0,0.2) if weather == 1 else Vector3.ZERO)
	rain.emitting = weather == 1
	game.environment.fog_enabled = weather == 2 or weather == 1
	game.environment.fog_density = 0.035 if weather == 2 else 0.008

func tick(delta: float):
	if not is_instance_valid(game.drone):
		return
	rain.position = game.drone.position + Vector3(0,10,0)
	refresh += delta
	if refresh >= 0.25:
		refresh = 0.0
		hour = fmod(hour+0.025,24.0) if time_mode == 0 else (12.0 if time_mode == 1 else 0.0)
		var daylight = clampf(sin((hour-6.0)*TAU/24.0),0.0,1.0)
		game.sun.rotation_degrees.x = -15.0-daylight*65.0
		game.sun.light_energy = 0.08+daylight*0.95
		game.environment.background_color = Color("101b36").lerp(Color("87b9db"),daylight)
		game.environment.ambient_light_energy = 0.2+daylight*0.45
		game.environment.fog_light_color = game.environment.background_color
		for n in windows:
			n.visible = daylight < 0.3 or game.quality == 1
			var m = (n as MeshInstance3D).material_override
			m.emission_enabled = daylight < 0.3
			m.emission = Color("ffd18a")
	if audio.playing:
		var playback = audio.get_stream_playback() as AudioStreamGeneratorPlayback
		if playback != null:
			for i in range(playback.get_frames_available()):
				var white = rng.randf_range(-1,1)
				noise = lerpf(noise,white,0.07)
				var sample = noise*(0.65 if weather == 3 else 0.25)+white*(0.16 if weather == 1 else 0.015)
				playback.push_frame(Vector2(sample,sample))
