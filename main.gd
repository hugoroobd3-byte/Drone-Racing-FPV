extends Node3D

var race
var world
var free_flight = false
var spawn = Vector3(0,5,0)
var map_id = 0
var world_root: Node3D
var environment: Environment
var graphics_button: Button
var difficulty_button: Button
var garage
var drone: CharacterBody3D
var camera: Camera3D
var hud: Label
var status: Label
var gates: Array[Node3D] = []
var points = [Vector3(0,5,-30), Vector3(0,7,-75), Vector3(45,8,-75), Vector3(65,5,-30), Vector3(35,6,15), Vector3(0,5,15)]
var gate_index = 0
var lap = 1
var elapsed = 0.0
var running = false
var finished = false
var tilt = false
var neutral = Vector3.ZERO
var yaw = 0.0
var touches = {}
var sticks = [Vector2.ZERO, Vector2.ZERO]
var pads: Array[Control] = []
var knobs: Array[ColorRect] = []
var third_person = false
var model: Node3D
var previous = Vector3.ZERO
var rotors: Array[Node3D] = []
var sensor_filtered = Vector2.ZERO
var sensor_wait = 0.0
var sensor_button: Button
var motor: AudioStreamPlayer
var motor_phase = 0.0
var sun: DirectionalLight3D
var quality = 0
var sensor_missing = 0.0
var sensor_readout: Label
var invert_sensor = false
var gyro_filtered = Vector3.ZERO
var damage = 0.0
var battery = 100.0
var flight_mode = 0
var sensitivity = 1.0
var pitch = 0.0
var roll = 0.0
var mode_button: Button
var sensitivity_button: Button
var traffic: Array[Node3D] = []
var city_materials = {}
var detail_nodes: Array[Node3D] = []



func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid = false, glow = false) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	if not glow:
		if city_materials.has(color):
			mat = city_materials[color]
		else:
			city_materials[color] = mat
	if glow:
		mat.emission_enabled = true
		mat.emission = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	if solid:
		var body = StaticBody3D.new()
		m.add_child(body)
		var collider = CollisionShape3D.new()
		var bounds = BoxShape3D.new()
		bounds.size = size
		collider.shape = bounds
		body.add_child(collider)
	return m

func _ready():
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("87b9db")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.65
	e.ambient_light_color = Color("dce9ff")
	environment = e
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-50,-30,0)
	sun.shadow_enabled = false
	world = preload("res://world.gd").new()
	add_child(world)
	world.game = self
	world.load_settings()
	world.build()
	drone = CharacterBody3D.new()
	add_child(drone)
	drone.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 0.55
	shape.shape = sphere
	drone.add_child(shape)
	model = Node3D.new()
	drone.add_child(model)
	build_drone()
	camera = Camera3D.new()
	drone.add_child(camera)
	camera.current = true
	camera.fov = 95
	make_ui()
	race = preload("res://race.gd").new()
	add_child(race)
	race.setup(self)
	race.difficulty = world.saved_difficulty
	difficulty_button.text = ["FÁCIL","NORMAL","DIFÍCIL"][race.difficulty]
	world.apply_quality()
	garage = preload("res://garage.gd").new()
	add_child(garage)
	garage.setup(self)
	var garage_button = add_action(ui_root,"GARAGEM",garage.toggle)
	garage_button.position = Vector2(10,105)
	motor = AudioStreamPlayer.new()
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = 22050
	stream.buffer_length = 0.12
	motor.stream = stream
	motor.volume_db = -22
	add_child(motor)
	motor.play()
	reset_race()

var osd: Control
var settings: PanelContainer
var stick_scale = 1.0
var stick_alpha = 0.55
var swap_sticks = false
var ui_root: Control

func make_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	ui_root = Control.new()
	layer.add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	osd = preload("res://osd.gd").new()
	osd.game = self
	ui_root.add_child(osd)
	osd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	osd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = Label.new()
	ui_root.add_child(hud)
	hud.hide()
	status = Label.new()
	ui_root.add_child(status)
	status.position = Vector2(180,65)
	status.add_theme_font_size_override("font_size",15)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(2):
		var pad = ColorRect.new()
		ui_root.add_child(pad)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pads.append(pad)
		var knob = ColorRect.new()
		pad.add_child(knob)
		knob.color = Color(0.2,0.85,0.95,0.75)
		knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		knobs.append(knob)
	layout_pads()
	ui_root.resized.connect(layout_pads)
	var menu = Button.new()
	ui_root.add_child(menu)
	menu.text = "CONFIG"
	menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	menu.offset_left = -300
	menu.offset_right = -190
	menu.offset_top = -48
	menu.offset_bottom = -10
	menu.pressed.connect(toggle_settings)
	settings = PanelContainer.new()
	ui_root.add_child(settings)
	settings.position = Vector2(235,45)
	settings.custom_minimum_size = Vector2(420,340)
	var column = VBoxContainer.new()
	settings.add_child(column)
	var title = Label.new()
	title.text = "CONFIGURAÇÕES DE VOO"
	column.add_child(title)
	var row = HBoxContainer.new()
	column.add_child(row)
	sensor_button = add_action(row,"SENSOR",toggle_sensor)
	add_action(row,"CÂMERA",toggle_camera)
	add_action(row,"REINICIAR",reset_from_menu)
	row = HBoxContainer.new()
	column.add_child(row)
	mode_button = add_action(row,"ANGLE",cycle_mode)
	sensitivity_button = add_action(row,"SENS 100%",cycle_sensitivity)
	var graphics = Button.new()
	graphics_button = graphics
	row.add_child(graphics)
	graphics.text = "ALTO" if quality == 1 else "BAIXO"
	graphics.pressed.connect(cycle_quality.bind(graphics))
	row = HBoxContainer.new()
	column.add_child(row)
	add_action(row,"INVERTER SENSOR",flip_sensor)
	add_action(row,"TROCAR LADOS",swap_controls)
	difficulty_button = Button.new()
	row.add_child(difficulty_button)
	difficulty_button.text = "NORMAL"
	difficulty_button.pressed.connect(func(): race.cycle(difficulty_button))
	add_slider(column,"Tamanho dos controles",0.7,1.25,stick_scale,change_scale)
	add_slider(column,"Opacidade dos controles",0.15,0.85,stick_alpha,change_alpha)
	sensor_readout = Label.new()
	column.add_child(sensor_readout)
	sensor_readout.add_theme_font_size_override("font_size",12)
	add_action(column,"VOLTAR AO VOO",toggle_settings)
	world.add_controls(column)
	settings.hide()
	mode_button.text = ["ANGLE","ACRO","HORIZON"][flight_mode]
	sensitivity_button.text = "SENS %d%%" % roundi(sensitivity*100)

func add_action(parent: Control, caption: String, action: Callable) -> Button:
	var button = Button.new()
	parent.add_child(button)
	button.text = caption
	button.pressed.connect(action)
	return button

func add_slider(parent: Control, caption: String, low: float, high: float, initial: float, action: Callable):
	var label = Label.new()
	label.text = caption
	parent.add_child(label)
	var slider = HSlider.new()
	parent.add_child(slider)
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = initial
	slider.value_changed.connect(action)

func layout_pads():
	if pads.size() != 2:
		return
	var side = 144.0 * stick_scale
	for i in range(2):
		var left_side = (i == 0) != swap_sticks
		pads[i].size = Vector2.ONE * side
		pads[i].position = Vector2(24 if left_side else ui_root.size.x-side-24,ui_root.size.y-side-24)
		pads[i].color = Color(0.04,0.12,0.18,stick_alpha)
		knobs[i].size = Vector2.ONE * side * 0.29
		knobs[i].position = (pads[i].size-knobs[i].size)/2

func change_scale(value: float):
	stick_scale = value
	layout_pads()

func change_alpha(value: float):
	stick_alpha = value
	layout_pads()

func swap_controls():
	swap_sticks = not swap_sticks
	layout_pads()

func toggle_settings():
	settings.visible = not settings.visible
	if not settings.visible:
		world.save_settings()
	touches.clear()
	sticks = [Vector2.ZERO,Vector2.ZERO]
	layout_pads()

func reset_from_menu():
	reset_race()
	toggle_settings()

func cycle_mode():
	flight_mode = (flight_mode+1)%3
	mode_button.text = ["ANGLE","ACRO","HORIZON"][flight_mode]
	pitch = 0.0
	roll = 0.0

func cycle_sensitivity():
	sensitivity = 0.6 if sensitivity >= 1.4 else sensitivity+0.4
	sensitivity_button.text = "SENS %d%%" % roundi(sensitivity*100)

func flip_sensor():
	invert_sensor = not invert_sensor

func cycle_quality(button: Button):
	quality = (quality+1)%2
	sun.shadow_enabled = quality == 1
	for n in detail_nodes:
		n.visible = quality == 1
	button.text = "ALTO" if quality == 1 else "BAIXO"

func reset_race():
	drone.position = spawn
	drone.velocity = Vector3.ZERO
	yaw = 0
	pitch = 0.0
	roll = 0.0
	drone.rotation = Vector3.ZERO
	gate_index = 0
	lap = 1
	elapsed = 0
	running = false
	finished = false
	previous = drone.position
	damage = 0.0
	battery = 100.0
	race.reset()
	for bot in race.bots:
		bot.node.visible = not free_flight
	for gate in gates:
		gate.visible = not free_flight
	status.text = "Exploração livre" if free_flight else "Prepare-se para a largada!"
	update_gates()
	update_camera()

func toggle_sensor():
	tilt = not tilt
	if tilt and OS.has_feature("web"):
		JavaScriptBridge.eval("""(function(){if(window.fpvMotionInstalled)return;window.fpvMotionInstalled=true;window.fpvMotion=[0,0,0,0,0,0,0];function listen(){window.addEventListener('devicemotion',function(e){const a=e.accelerationIncludingGravity,r=e.rotationRate;if(!a)return;window.fpvMotion=[a.x||0,a.y||0,a.z||0,r?(r.beta||0)*Math.PI/180:0,r?(r.gamma||0)*Math.PI/180:0,r?(r.alpha||0)*Math.PI/180:0,Date.now()];});}if(typeof DeviceMotionEvent==='undefined'){window.fpvMotionInstalled=false;return;}if(typeof DeviceMotionEvent.requestPermission==='function'){DeviceMotionEvent.requestPermission().then(function(p){if(p==='granted')listen();else window.fpvMotionInstalled=false;}).catch(function(){window.fpvMotionInstalled=false;});}else listen();})()""", true)
	neutral = Vector3.ZERO
	sensor_filtered = Vector2.ZERO
	sensor_wait = 0.0
	sensor_button.text = "CALIBRANDO" if tilt else "SENSOR"
	status.text = "Mantenha o celular imóvel." if tilt else "Sensor desligado."

func toggle_camera():
	third_person = not third_person
	update_camera()

func update_camera():
	camera.position = Vector3(0,2.2,5.5) if third_person else Vector3(0,0.15,-0.55)
	camera.rotation_degrees = Vector3(-12,0,0) if third_person else Vector3.ZERO
	model.visible = third_person

func update_gates():
	for i in range(gates.size()):
		for m in gates[i].get_children():
			var c = Color("ffcc33") if i == gate_index else Color("28b9d6")
			m.material_override.albedo_color = c
			m.material_override.emission = c

func _input(event):
	if (is_instance_valid(settings) and settings.visible) or (is_instance_valid(garage) and garage.panel.visible):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for i in range(2):
				if pads.size() == 2 and pads[i].get_global_rect().has_point(event.position) and not touches.values().has(i):
					touches[event.index] = i
					set_stick(i,event.position)
		else:
			if touches.has(event.index):
				var i = touches[event.index]
				sticks[i] = Vector2.ZERO
				knobs[i].position = (pads[i].size-knobs[i].size)/2
				touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		set_stick(touches[event.index],event.position)

func set_stick(i: int, pos: Vector2):
	sticks[i] = ((pos-pads[i].global_position-pads[i].size/2)/(pads[i].size.x*0.42)).limit_length()
	knobs[i].position = (pads[i].size-knobs[i].size)/2+sticks[i]*pads[i].size.x*0.33

func _physics_process(delta):
	if settings.visible or garage.panel.visible:
		return
	if not free_flight and (not race.tick(delta) or finished):
		return
	var left = sticks[0]
	var right = sticks[1]
	left += Vector2(float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)),float(Input.is_physical_key_pressed(KEY_F))-float(Input.is_physical_key_pressed(KEY_R)))
	right += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if tilt:
		var sample = Input.get_accelerometer()
		var gyro = Input.get_gyroscope()
		if OS.has_feature("web"):
			var motion = JavaScriptBridge.eval("JSON.stringify(window.fpvMotion && Date.now()-window.fpvMotion[6]<1500 ? window.fpvMotion : [0,0,0,0,0,0])", true)
			var values = JSON.parse_string(str(motion))
			if values is Array and values.size() >= 6:
				sample = Vector3(float(values[0]),float(values[1]),float(values[2]))
				gyro = Vector3(float(values[3]),float(values[4]),float(values[5]))
		gyro_filtered = gyro_filtered.lerp(gyro, 1.0-exp(-8.0*delta))
		sensor_readout.text = "ACC %.2f %.2f %.2f | GYRO %.2f %.2f %.2f" % [sample.x,sample.y,sample.z,gyro.x,gyro.y,gyro.z]
		if sample.length() > 0.5:
			if sensor_wait < 0.7:
				neutral = sample if sensor_wait == 0.0 else neutral.lerp(sample, 0.12)
				sensor_wait += delta
			else:
				sensor_button.text = "SENSOR ON"
				var a = sample-neutral
				var raw = Vector2(a.y, a.x)/3.5
				if raw.length() < 0.08:
					raw = Vector2.ZERO
				sensor_filtered = sensor_filtered.lerp(raw.limit_length(), 1.0-exp(-8.0*delta))
				right += sensor_filtered * (-1.0 if invert_sensor else 1.0)
		else:
			sensor_button.text = "SEM LEITURA"
			sensor_filtered = Vector2.ZERO
	left = left.limit_length()
	right = right.limit_length()
	running = true
	if running:
		elapsed += delta
	yaw -= left.x*2.1*sensitivity*delta
	right = (right*sensitivity).limit_length()
	var blend = 1.0-exp(-7.0*delta)
	if flight_mode == 0:
		pitch = lerpf(pitch,-right.y*0.65,blend)
		roll = lerpf(roll,-right.x*0.65,blend)
	else:
		pitch = wrapf(pitch-right.y*2.8*delta,-PI,PI)
		roll = wrapf(roll-right.x*2.8*delta,-PI,PI)
		if flight_mode == 2 and right.length() < 0.35:
			pitch = lerp_angle(pitch,0.0,blend)
			roll = lerp_angle(roll,0.0,blend)
	drone.rotation.y = yaw
	var target: Vector3 = drone.basis * Vector3(right.x*20,-left.y*12,right.y*34*garage.speed_factor())
	if flight_mode != 0:
		var attitude = Basis.from_euler(Vector3(pitch,0,roll))
		var thrust = drone.basis * (attitude * Vector3.UP) * (9.81-left.y*8.0)
		target = drone.velocity + (thrust-Vector3.UP*9.81-drone.velocity*0.35)*delta*2.4
		target = target.limit_length(38.0*garage.speed_factor())
	var authority = 1.0-damage*0.005
	if battery <= 0.0:
		target = Vector3(0,-3,0)
	var acceleration = (target*authority-drone.velocity)*2.4
	acceleration = acceleration.limit_length(22.0*garage.acceleration_factor())
	drone.velocity += acceleration*delta
	drone.velocity += world.wind * delta
	if running:
		battery = maxf(0.0,battery-delta*(0.08+right.length()*0.25)/garage.battery_factor())
	previous = drone.position
	var impact_speed = drone.velocity.length()
	drone.move_and_slide()
	drone.position.y = clamp(drone.position.y,0.65,65.0)
	model.rotation.z = roll
	model.rotation.x = pitch
	if not third_person:
		camera.rotation = Vector3(pitch,0,roll)
	else:
		camera.rotation = Vector3(deg_to_rad(-12),0,0)
	if drone.get_slide_collision_count() > 0:
		damage = minf(100.0,damage+impact_speed*delta*2.0)
		status.text = "Colisão! Retome o circuito."
	if free_flight:
		return
	var g = gates[gate_index]
	var a = g.to_local(previous)
	var b = g.to_local(drone.position)
	if a.z < 0 and b.z >= 0 or a.z > 0 and b.z <= 0:
		var hit = a.lerp(b,a.z/(a.z-b.z))
		if abs(hit.x)<3.65 and abs(hit.y)<3.65:
			gate_index += 1
			status.text = "Checkpoint concluído!"
			if gate_index == gates.size():
				gate_index = 0
				race.lap_completed()
				lap += 1
				if lap > 3:
					finished = true
					race.complete()
					drone.velocity = Vector3.ZERO
					status.text = "CORRIDA CONCLUÍDA! Tempo: %.2f s" % elapsed
			update_gates()
	hud.text = "VOLTA %d/3   PORTAL %d/6   %.1fs\n%d km/h   ALT %.1f m | BAT %d%% | DANO %d%%" % [mini(lap,3),gate_index+1,elapsed,int(drone.velocity.length()*3.6),drone.position.y,int(battery),int(damage)]

func _process(delta):
	if not is_instance_valid(drone):
		return
	for car in traffic:
		car.position.z += delta * float(car.get_meta("speed"))
		if car.position.z > 48.0:
			car.position.z = -108.0
		elif car.position.z < -108.0:
			car.position.z = 48.0
	world.tick(delta)
	osd.queue_redraw()
	var speed = drone.velocity.length()
	for i in range(rotors.size()):
		rotors[i].rotate_y(delta*(35.0+speed*3.0)*(1 if i%2 == 0 else -1))
	if is_instance_valid(motor) and motor.playing:
		var playback = motor.get_stream_playback() as AudioStreamGeneratorPlayback
		if playback != null:
			for i in range(playback.get_frames_available()):
				motor_phase = fmod(motor_phase+TAU*(95.0+speed*4.0)/22050.0,TAU)
				var wave = sin(motor_phase)*0.35+sin(motor_phase*3.0)*0.15
				playback.push_frame(Vector2(wave,wave))

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	m.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.55
	mat.roughness = 0.42
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m

func build_drone():
	var carbon = Color("24292e")
	for h in [-0.12,0.12]:
		box(model,Vector3(0,h,0),Vector3(0.48,0.045,0.85),carbon)
	for x in [-0.19,0.19]:
		for z in [-0.32,0.32]:
			cylinder(model,Vector3(x,0,z),0.025,0.28,Color("a5a9ad"))
	box(model,Vector3(0,0.23,0.1),Vector3(0.38,0.19,0.58),Color("41454a"))
	box(model,Vector3(0,0.24,0.1),Vector3(0.4,0.2,0.08),Color("17191b"))
	box(model,Vector3(0,0,-0.42),Vector3(0.24,0.22,0.18),Color("151719"))
	var lens = cylinder(model,Vector3(0,0,-0.54),0.09,0.12,Color("18394d"))
	lens.rotation.x = PI/2
	for x in [-0.65,0.65]:
		for z in [-0.65,0.65]:
			var arm = box(model,Vector3(x/2,-0.08,z/2),Vector3(0.14,0.07,0.95),carbon)
			arm.rotation.y = atan2(x,z)
			cylinder(model,Vector3(x,0.02,z),0.15,0.14,Color("ad392c"))
			cylinder(model,Vector3(x,0.11,z),0.12,0.07,Color("363b40"))
			var rotor = Node3D.new()
			model.add_child(rotor)
			rotor.position = Vector3(x,0.19,z)
			rotors.append(rotor)
			for blade in range(3):
				var pivot = Node3D.new()
				rotor.add_child(pivot)
				pivot.rotation.y = blade*TAU/3.0
				box(pivot,Vector3(0.20,0,0),Vector3(0.38,0.025,0.095),Color("8798a0"))
			cylinder(rotor,Vector3.ZERO,0.045,0.06,Color("d0d2d3"))
			box(model,Vector3(x,-0.09,z),Vector3(0.12,0.035,0.12),Color.CYAN if z<0 else Color.RED,false,true)

func city_detail(n: Node3D):
	n.visible = quality == 1
	detail_nodes.append(n)

func build_city():
	var rng = RandomNumberGenerator.new()
	rng.seed = 71
	var asphalt = Color("343b43")
	var pavement = Color("a4a3a0")
	for x in [0.0,45.0,65.0]:
		box(world_root,Vector3(x,0.025,-30),Vector3(14,0.05,156),asphalt)
		for side in [-1.0,1.0]:
			box(world_root,Vector3(x+side*8,0.10,-30),Vector3(2,0.2,156),pavement,true)
		for z in range(-105,49,8):
			box(world_root,Vector3(x,0.06,z),Vector3(0.15,0.02,3.5),Color("e9d9a5"))
	for z in [-75.0,-30.0,15.0]:
		box(world_root,Vector3(25,0.035,z),Vector3(106,0.05,14),asphalt)
		for x in range(-25,76,8):
			box(world_root,Vector3(x,0.07,z),Vector3(3.5,0.02,0.15),Color("e9d9a5"))
	for x in range(-65,116,20):
		for z in range(-125,66,20):
			if x > -15 and x < 85 and z > -95 and z < 35:
				continue
			var h = rng.randf_range(7,30)
			var color = Color.from_hsv(rng.randf_range(0.05,0.65),0.12,rng.randf_range(0.45,0.75))
			box(world_root,Vector3(x,h/2,z),Vector3(13,h,13),color,true)
			box(world_root,Vector3(x,h+0.15,z),Vector3(13.5,0.3,13.5),Color("535b60"))
			for floor_i in range(1,int(h/3)):
				city_detail(box(world_root,Vector3(x,floor_i*3,z+6.51),Vector3(10,0.9,0.04),Color("314958")))
				var window_mesh = detail_nodes.back() as MeshInstance3D
				window_mesh.material_override = window_mesh.material_override.duplicate()
				world.windows.append(detail_nodes.back())
	for z in range(-100,46,18):
		if abs(z+75)<10 or abs(z+30)<10 or abs(z-15)<10:
			continue
		for x in [-8.0,53.0]:
			box(world_root,Vector3(x,2.5,z),Vector3(0.15,5,0.15),Color("59636b"))
			box(world_root,Vector3(x+0.7,5,z),Vector3(1.5,0.15,0.3),Color("59636b"))
			city_detail(box(world_root,Vector3(x+1.3,4.9,z),Vector3(0.5,0.1,0.35),Color("fff1bd"),false,true))
			box(world_root,Vector3(x,1.2,z+5),Vector3(0.35,2.4,0.35),Color("75543a"))
			var tree = MeshInstance3D.new()
			var crown = SphereMesh.new()
			crown.radius = 1.6
			crown.height = 3.2
			crown.radial_segments = 8
			crown.rings = 4
			tree.mesh = crown
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color("3f7848")
			tree.material_override = mat
			world_root.add_child(tree)
			tree.position = Vector3(x,3,z+5)
	# Tunnel on the first straight, with clearance above the checkpoint.
	for x in [-6.5,6.5]:
		box(world_root,Vector3(x,5.5,-51),Vector3(0.7,11,22),Color("777f83"),true)
	box(world_root,Vector3(0,11.5,-51),Vector3(14,1,22),Color("777f83"),true)
	for z in [-60.0,-54.0,-48.0,-42.0]:
		city_detail(box(world_root,Vector3(0,10.95,z),Vector3(8,0.08,0.2),Color("f3e9c4"),false,true))
	for i in range(6):
		var car = Node3D.new()
		world_root.add_child(car)
		car.position = Vector3(42 if i%2==0 else 48,0.0,-100+i*24)
		car.set_meta("speed",7.0 if i%2==0 else -7.0)
		if i%2!=0:
			car.rotation.y = PI
		box(car,Vector3(0,0.65,0),Vector3(1.8,0.8,3.8),Color.from_hsv(i/6.0,0.65,0.75))
		box(car,Vector3(0,1.2,-0.15),Vector3(1.55,0.65,1.9),Color("324a59"))
		for x in [-0.9,0.9]:
			for z in [-1.2,1.2]:
				var wheel = cylinder(car,Vector3(x,0.4,z),0.34,0.22,Color("202226"))
				wheel.rotation.z = PI/2
		traffic.append(car)
