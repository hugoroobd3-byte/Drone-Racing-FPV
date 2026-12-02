extends Node

const NAMES = ["Scout", "Racer", "Viper", "Phantom", "Titan"]
const PRICES = [0, 650, 1200, 1900, 2800]
const SPEED = [1.0, 1.08, 1.15, 1.22, 1.30]
const COLORS = [Color("ad392c"), Color("29c9e0"), Color("e8b43c"), Color("8c61e8"), Color("e8e8e8")]
const PARTS = ["Motor", "Bateria", "Hélices"]
var game
var money = 300
var xp = 0
var owned = [0]
var selected = 0
var viewed = 0
var upgrades = {}
var paints = {}
var panel: PanelContainer
var info: Label
var purchase: Button
var part_buttons: Array[Button] = []
var preview: Node3D
var message = ""

func setup(g):
	game = g
	load_progress()
	panel = PanelContainer.new()
	game.ui_root.add_child(panel)
	panel.position = Vector2(175,35)
	panel.custom_minimum_size = Vector2(610,465)
	var col = VBoxContainer.new()
	panel.add_child(col)
	info = Label.new()
	col.add_child(info)
	var view = SubViewportContainer.new()
	view.custom_minimum_size = Vector2(580,190)
	view.stretch = true
	col.add_child(view)
	var vp = SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	view.add_child(vp)
	var cam = Camera3D.new()
	vp.add_child(cam)
	cam.position = Vector3(2.5,2.0,3.4)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var light = DirectionalLight3D.new()
	vp.add_child(light)
	light.rotation_degrees = Vector3(-45,-35,0)
	preview = Node3D.new()
	vp.add_child(preview)
	var row = HBoxContainer.new()
	col.add_child(row)
	game.add_action(row,"ANTERIOR",browse.bind(-1))
	game.add_action(row,"PRÓXIMO",browse.bind(1))
	purchase = game.add_action(row,"COMPRAR",buy_or_equip)
	game.add_action(row,"COR",paint)
	row = HBoxContainer.new()
	col.add_child(row)
	for i in range(3):
		part_buttons.append(game.add_action(row,PARTS[i],upgrade.bind(i)))
	game.add_action(col,"VOLTAR AO VOO",toggle)
	panel.hide()
	apply_model()

func levels(id: int) -> Array:
	return upgrades.get(str(id),[0,0,0])

func load_progress():
	var cfg = ConfigFile.new()
	if cfg.load("user://garage.cfg") != OK:
		return
	money = maxi(0,int(cfg.get_value("profile","money",300)))
	xp = maxi(0,int(cfg.get_value("profile","xp",0)))
	owned = cfg.get_value("profile","owned",[0])
	selected = clampi(int(cfg.get_value("profile","selected",0)),0,4)
	if not owned.has(selected):
		selected = 0
	upgrades = cfg.get_value("profile","upgrades",{})
	paints = cfg.get_value("profile","paints",{})

func save_progress():
	var cfg = ConfigFile.new()
	for k in {"money":money,"xp":xp,"owned":owned,"selected":selected,"upgrades":upgrades,"paints":paints}:
		var values = {"money":money,"xp":xp,"owned":owned,"selected":selected,"upgrades":upgrades,"paints":paints}
		cfg.set_value("profile",k,values[k])
	if cfg.save("user://garage.cfg") != OK:
		message = "Falha ao salvar progresso"

func toggle():
	panel.visible = not panel.visible
	game.touches.clear()
	game.sticks = [Vector2.ZERO,Vector2.ZERO]
	game.layout_pads()
	if panel.visible:
		viewed = selected
		refresh()

func browse(step: int):
	viewed = posmod(viewed+step,5)
	message = ""
	refresh()

func buy_or_equip():
	if not owned.has(viewed):
		if money < PRICES[viewed]:
			return
		money -= PRICES[viewed]
		owned.append(viewed)
	selected = viewed
	apply_model()
	save_progress()
	refresh()

func upgrade(i: int):
	var l = levels(viewed)
	var cost = 150*(int(l[i])+1)
	if not owned.has(viewed) or l[i] >= 3 or money < cost:
		return
	money -= cost
	l[i] += 1
	upgrades[str(viewed)] = l
	save_progress()
	refresh()

func paint():
	if not owned.has(viewed):
		return
	paints[str(viewed)] = (int(paints.get(str(viewed),viewed))+1)%COLORS.size()
	apply_model()
	save_progress()
	refresh()

func apply_model():
	game.model.scale = Vector3(1.0+selected*0.06,1.0,1.0+selected*0.04)
	for m in game.model.get_children():
		if m is MeshInstance3D and m.material_override != null and m.material_override.albedo_color == Color("ad392c"):
			m.set_meta("paintable",true)
		if m.has_meta("paintable"):
			m.material_override = m.material_override.duplicate()
			m.material_override.albedo_color = COLORS[int(paints.get(str(selected),selected))]

func refresh():
	info.text = "GARAGEM | $%d | XP %d | Nível %d\n%s • velocidade +%d%% %s" % [money,xp,1+floori(xp/250.0),NAMES[viewed],roundi((SPEED[viewed]-1)*100),message]
	purchase.text = "EQUIPADO" if selected == viewed else ("EQUIPAR" if owned.has(viewed) else "COMPRAR $%d" % PRICES[viewed])
	purchase.disabled = selected == viewed or (not owned.has(viewed) and money < PRICES[viewed])
	var l = levels(viewed)
	for i in range(3):
		part_buttons[i].text = "%s %d/3 $%d" % [PARTS[i],l[i],150*(l[i]+1)]
		part_buttons[i].disabled = not owned.has(viewed) or l[i]>=3 or money<150*(l[i]+1)
	for child in preview.get_children():
		preview.remove_child(child)
		child.queue_free()
	var color = COLORS[int(paints.get(str(viewed),viewed))]
	game.box(preview,Vector3.ZERO,Vector3(0.48+viewed*0.04,0.24,0.85),Color.DARK_GRAY)
	for x in [-0.65,0.65]:
		for z in [-0.65,0.65]:
			var arm = game.box(preview,Vector3(x/2,0,z/2),Vector3(0.13,0.07,0.95),Color.DARK_GRAY)
			arm.rotation.y = atan2(x,z)
			game.cylinder(preview,Vector3(x,0.1,z),0.15,0.18,color)
			game.box(preview,Vector3(x,0.22,z),Vector3(0.7,0.025,0.10),Color.LIGHT_GRAY)

func _process(delta):
	if is_instance_valid(panel) and panel.visible:
		preview.rotate_y(delta*0.65)

func reward(place: int, difficulty: int) -> String:
	var cash = (80+maxi(0,8-place)*35)*(difficulty+1)
	var earned = 40+maxi(0,8-place)*15
	money += cash
	xp += earned
	save_progress()
	return "+$%d | +%d XP" % [cash,earned]

func speed_factor() -> float:
	return SPEED[selected]*(1.0+0.05*levels(selected)[0])

func battery_factor() -> float:
	return 1.0+0.18*levels(selected)[1]

func acceleration_factor() -> float:
	return 1.0+0.08*levels(selected)[2]
