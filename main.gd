extends Node3D

var hero = CharacterBody3D.new()
var suit = Node3D.new()
var cam = Camera3D.new()
var mats = {}
var blocks = []
var cars = []
var shards = []
var diving = false
var debris = []
var moving = []
var dust = []
var arms = []
var legs = []
var yaw = -0.67
var pitch = 0.08
var fly = true
var cooldown = 0.0
var shake = 0.0
var count = 0
var total = 0
var clock = 0.0
var bench = -1.0
var samples = []
var result = ""
var hud = CanvasLayer.new()
var status
var info
var message
var sounds = []
var cube = BoxMesh.new()
var dot_mesh = SphereMesh.new()
var quality = 1.0
var paused = false
var web = OS.has_feature("web")
var active_limit = 320
var captured = false
var skip_motion = false

func pause_game(value):
	paused = value
	get_tree().paused = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	captured = false
	skip_motion = web

var smoke_tex = GradientTexture2D.new()

func mat(code):
	if code is Material: return code
	if not mats.has(code):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(code)
		m.roughness = 0.76
		mats[code] = m
	return mats[code]

func part(parent,p,s,c,roundish=false):
	var n = MeshInstance3D.new()
	n.mesh = dot_mesh if roundish else cube
	n.material_override = mat(c)
	n.position = p
	n.scale = s
	parent.add_child(n)
	return n

func solid(parent,size,pos=Vector3.ZERO):
	var col = CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	col.position = pos
	parent.add_child(col)

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	hero.process_mode = Node.PROCESS_MODE_PAUSABLE
	seed(741)
	Engine.max_fps = 60
	if web: active_limit = 160
	dot_mesh.height = 1
	dot_mesh.radius = 0.5
	dot_mesh.radial_segments = 16
	dot_mesh.rings = 9
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("3979b0")
	sky.sky_horizon_color = Color("ffe1bc")
	sky.ground_horizon_color = sky.sky_horizon_color
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bcd4f7")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_density = 0.006
	env.fog_light_color = Color("ffd8b8")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if web:
		sky.sky_horizon_color = Color("a6c4d5")
		sky.sky_curve = .38
		env.fog_density = .0024
		env.fog_light_color = Color("95acbd")
		env.ambient_light_energy = .46
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36,-43,0)
	sun.light_color = Color("ffe1b0")
	sun.light_energy = .84 if web else 2.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 72 if web else 108
	add_child(sun)
	smoke_tex.width = 64
	smoke_tex.height = 64
	smoke_tex.fill = GradientTexture2D.FILL_RADIAL
	smoke_tex.fill_from = Vector2(.5,.5)
	smoke_tex.fill_to = Vector2(1,.5)
	smoke_tex.gradient = Gradient.new()
	smoke_tex.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	city()
	batch_scenery()
	player()
	add_child(cam)
	cam.fov = 69
	ui()
	audio()
	if web:
		_process(0.0)
		pause_game(true)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if "--controls" in OS.get_cmdline_user_args(): controls_test()
	if "--stress" in OS.get_cmdline_user_args(): bench = 0
	if "--test" in OS.get_cmdline_user_args(): test()

# Batch street furniture and skyline by material to reduce renderer submissions.
func batch_scenery():
	var groups = {}
	for item in find_children("*","MeshInstance3D",true,false):
		if item.get_parent() is RigidBody3D: continue
		if item.mesh!=cube and item.mesh!=dot_mesh: continue
		var key = [item.mesh,item.material_override]
		if not groups.has(key): groups[key] = []
		groups[key].append(item.global_transform)
		item.queue_free()
	for key in groups:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = groups[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,groups[key][i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = key[1]
		add_child(node)

func city():
	var ground = StaticBody3D.new()
	add_child(ground)
	part(ground,Vector3(0,-.25,0),Vector3(340,.5,340),"303b48")
	solid(ground,Vector3(340,.5,340),Vector3(0,-.25,0))
	for i in range(60):
		var a = i*TAU/60
		var h = randf_range(10,74)
		var p = Vector3(sin(a),0,cos(a))*randf_range(117,150)
		part(self,p+Vector3.UP*h/2,Vector3(12,h,14),"526884")
		for j in range(1,int(h/4)):
			part(self,p+Vector3.UP*j*4,Vector3(12.1,.6,14.1),"94aec1")
	for axis in [0,1]:
		var street = Node3D.new()
		add_child(street)
		street.rotation.y = axis*PI/2
		for x in [-36,0,36]:
			for z in range(-65,66,5):
				if abs(z)%36 < 6 or abs(z)%36>30: continue
				part(street,Vector3(x,.015,z),Vector3(.14,.02,2.6),"ffd27a")
				for side in [-1,1]:
					part(street,Vector3(x+side*6,.01,z),Vector3(.1,.02,5),"e7e1cc")
			for z in [-36,0,36]:
				for k in range(-5,6):
					part(street,Vector3(x+k,.02,z+8),Vector3(.53,.02,2.5),"dedbcd")
	for x in [-18,18]:
		for z in [-36,0,36]:
			var p = Vector3(x,0,z)
			part(self,p+Vector3.UP*.06,Vector3(22,.12,22),"aaa49a")
			tower(p,[6,9,5,8,5,7][blocks.size()])
			for sign_x in [-1,1]:
				for sign_z in [-1,1]:
					var q = p+Vector3(sign_x*9.6,0,sign_z*9.6)
					part(self,q+Vector3.UP*2.6,Vector3(.13,5.2,.13),"273544")
					part(self,q+Vector3(sign_x*.76,5.2,0),Vector3(1.65,.16,.42),"efe6cb")
					car(p+Vector3(sign_x*12.5,0,sign_z*5))
				for j in range(-3,4):
					part(self,p+Vector3(j*3,.126,sign_x*9.6),Vector3(.035,.01,2.6),"706d69")

func car(p):
	var vehicle = RigidBody3D.new()
	vehicle.position = p+Vector3.UP*.74
	vehicle.mass = 12
	vehicle.collision_layer = 8
	vehicle.collision_mask = 13
	vehicle.freeze = true
	vehicle.process_mode = Node.PROCESS_MODE_PAUSABLE
	solid(vehicle,Vector3(1.82,1.42,4.1))
	add_child(vehicle)
	cars.append(vehicle)
	p = Vector3.DOWN*.74
	var color = ["b74027","e79922","324357","c9cbd2"].pick_random()
	part(vehicle,p+Vector3.UP*.62,Vector3(1.83,.7,4.1),color)
	part(vehicle,p+Vector3.UP*1.15,Vector3(1.65,.57,2.45),"223444")
	part(vehicle,p+Vector3.UP*1.46,Vector3(1.68,.09,2.48),color)
	for side in [-1,1]:
		part(vehicle,p+Vector3(side*.66,.7,2.06),Vector3(.44,.22,.04),"ffc880")
		for end in [-1,1]:
			part(vehicle,p+Vector3(.9*side,.38,1.36*end),Vector3(.23,.74,.74),"141921",true)

# Reuse one baked mesh per facade configuration across the district.
var templates = {}
func module(style,x,z,y):
	var key = [style,x,z,y==0,y%3==2]
	if templates.has(key): return templates[key]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall = ["bc6950","c6bca6","53667b"][style]
	panel(st,Vector3.ZERO,Vector3(5.97,3.88,5.97),wall)
	panel(st,Vector3(0,1.79,0),Vector3(6.09,.34,6.09),"e3cfaf" if y%3==2 else "394450")
	for a in range(4):
		if [z==-1,x==-1,z==1,x==1][a]:
			for i in [-1,0,1]:
				var w = 1.65 if style!=0 else 1.38
				var h = 3 if y==0 else 2.42
				panel(st,Vector3(i*1.9,-.12,-3),Vector3(w+.18,h+.18,.14),"252e39",a)
				panel(st,Vector3(i*1.9,-.12,-3.09),Vector3(w,h,.08),["395469","5a7888","829caa","324658","eeba78"].pick_random(),a)
				panel(st,Vector3(i*1.9,.54,-3.15),Vector3(w,.08,.06),"24323e",a)
				panel(st,Vector3(i*1.9,-h*.5-.16,-3.15),Vector3(w+.22,.13,.32),"dbccb5",a)
			if y==0: panel(st,Vector3(0,1.46,-3.52),Vector3(5.94,.22,1.22),["b53428","1a595b","e59b34"][style],a)
	var mesh = st.commit()
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0,m)
	templates[key] = mesh
	return mesh

var arrays
func panel(st,p,s,c,a=0):
	if arrays==null: arrays=cube.get_mesh_arrays()
	var rot = Basis(Vector3.UP,a*PI/2)
	for idx in arrays[Mesh.ARRAY_INDEX]:
		st.set_normal(rot*arrays[Mesh.ARRAY_NORMAL][idx])
		st.set_color(Color(c))
		st.add_vertex(rot*(p+arrays[Mesh.ARRAY_VERTEX][idx]*s))

func tower(p,h):
	var cells = {}
	var style = blocks.size()%3
	blocks.append(cells)
	for y in h:
		for x in range(-1,2):
			for z in range(-1,2):
				var b = StaticBody3D.new()
				b.position = p+Vector3(x*6,2+y*4,z*6)
				add_child(b)
				var skin = MeshInstance3D.new()
				skin.mesh = module(style,x,z,y)
				b.add_child(skin)
				solid(b,Vector3(6,4,6))
				cells[Vector3i(x,y,z)] = b
				total += 1

func player():
	add_child(hero)
	hero.position = Vector3(0,6,17)
	hero.collision_layer = 2
	hero.collision_mask = 9
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = .39
	shape.shape.height = 1.96
	hero.add_child(shape)
	hero.add_child(suit)
	var navy = "122137"
	var red = "e34928"
	var silver = "dae2de"
	part(suit,Vector3(0,.38,0),Vector3(.66,.78,.42),navy,true)
	part(suit,Vector3.ZERO,Vector3(.46,.59,.34),navy,true)
	part(suit,Vector3(0,-.13,0),Vector3(.5,.32,.36),navy,true)
	part(suit,Vector3(0,.84,0),Vector3(.34,.431,.365),navy,true)
	part(suit,Vector3(0,.87,-.06),Vector3(.35,.12,.31),"ffa84b",true)
	part(suit,Vector3(0,.005,0),Vector3(.478,.087,.36),silver)
	for side in [-1,1]:
		var stripe = part(suit,Vector3(.119*side,.447,.205),Vector3(.095,.38,.042),red)
		stripe.rotation.z = -side*.73
		var arm = Node3D.new()
		suit.add_child(arm)
		arm.position = Vector3(.338*side,.55,0)
		arms.append(arm)
		arm.rotation.z = side*.17
		part(arm,Vector3.ZERO,Vector3(.25,.25,.31),red,true)
		part(arm,Vector3(0,-.17,0),Vector3(.209,.437,.23),navy,true)
		part(arm,Vector3(0,-.492,-.06),Vector3(.19,.4,.212),silver,true).rotation.x = .28
		part(arm,Vector3(0,-.714,-.117),Vector3(.164,.226,.194),red,true)
		var leg = Node3D.new()
		suit.add_child(leg)
		legs.append(leg)
		leg.position = Vector3(.135*side,-.155,0)
		part(leg,Vector3(0,-.172,0),Vector3(.243,.537,.284),navy,true)
		part(leg,Vector3(0,-.566,0),Vector3(.196,.49,.23),navy,true)
		part(leg,Vector3(0,-.757,-.05),Vector3(.2,.164,.356),red,true)

func puff(p):
	var cloud = Sprite3D.new()
	cloud.texture = smoke_tex
	cloud.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cloud.pixel_size = .12
	cloud.modulate = Color(.83,.73,.62,.8)
	cloud.position = p
	add_child(cloud)
	dust.append(cloud)
	if dust.size()>(48 if web else 90): dust.pop_front().queue_free()

func fracture_mesh():
	# Different skewed corners give chunks chipped silhouettes. Simple colliders
	# keep collision costs independent of the number of triangles.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners = {}
	for idx in arrays[Mesh.ARRAY_INDEX]:
		var v = arrays[Mesh.ARRAY_VERTEX][idx]
		if not corners.has(v):
			corners[v] = v*Vector3(randf_range(.42,1.25),randf_range(.48,1.25),randf_range(.5,1.16))
		st.add_vertex(corners[v])
	st.generate_normals()
	return st.commit()

func rubble(p,dir):
	if shards.is_empty():
		for i in 9: shards.append(fracture_mesh())
	for j in 3:
		if debris.size()>=active_limit:
			var old = debris.pop_front()
			if is_instance_valid(old): old.queue_free()
		var b = RigidBody3D.new()
		b.position = p+Vector3(j-1,.2*randf(),randf_range(-1,1))
		var size = Vector3(randf_range(.59,1.65),randf_range(.43,.94),randf_range(.72,1.65))
		part(b,Vector3.ZERO,size,["887666","b9aa95","604d47"].pick_random()).mesh = shards.pick_random()
		solid(b,size)
		b.collision_layer = 4
		b.collision_mask = 5
		b.process_mode = Node.PROCESS_MODE_PAUSABLE
		b.linear_velocity = dir*randf_range(1,6)+Vector3(randf_range(-3,3),randf_range(1,6),randf_range(-3,3))
		b.angular_velocity = Vector3(randf(),randf(),randf())*5
		add_child(b)
		debris.append(b)
	# Retained, non-simulated ruins remain when the dynamic pool rotates.
	var scar = part(self,Vector3(p.x,.3,p.z),Vector3(4.6,1,3.7),"75685c")
	scar.mesh = shards.pick_random()
	scar.rotation = Vector3(randf_range(-.2,.2),randf()*PI,randf_range(-.22,.22))

func break_cell(cells,k,dir,fall):
	var body = cells[k]
	cells.erase(k)
	count += 1
	body.collision_layer = 0
	if fall:
		moving.append([body,randf_range(-2,1),dir])
	else:
		puff(body.position)
		rubble(body.position,dir)
		body.queue_free()

func hit(p,r,dir):
	var before = count
	for car_body in cars:
		var dist = car_body.position.distance_to(p)
		if dist>r*1.8: continue
		car_body.freeze = false
		car_body.sleeping = false
		var impulse = p.direction_to(car_body.position)
		impulse.y = 1.1
		car_body.linear_velocity = impulse*(r*2.2-dist*.65)
		car_body.angular_velocity = Vector3(randf_range(-3,3),1.2,2.1)
	for cells in blocks:
		var removed = false
		for k in cells.keys():
			var d = (cells[k].position-p).abs()-Vector3(3,2,3)
			if d.max(Vector3.ZERO).length() < r:
				break_cell(cells,k,dir,false)
				removed = true
		if not removed: continue
		# Each floor can cantilever one bay from a supported column.
		var supported = {}
		for k in cells:
			if k.y==0 or supported.has(k+Vector3i.DOWN):
				supported[k] = true
		for k in cells.keys():
			if supported.has(k): continue
			var adjacent = false
			for step in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				if supported.has(k+step): adjacent = true
			if not adjacent: break_cell(cells,k,dir,true)
	if count>before:
		shake = .26
		boom()
	return count-before

func aim():
	return -Basis.from_euler(Vector3(pitch,yaw,0)).z

func ray(start,end):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end,1))

func strike(big):
	if cooldown>0: return
	var aim_hit = ray(cam.position,cam.position+aim()*100)
	var target = cam.position+aim()*100 if aim_hit.is_empty() else aim_hit.position
	var dir = hero.position.direction_to(target)
	var contact = ray(hero.position,hero.position+dir*min(90.0,hero.position.distance_to(target)+.8))
	var end = target if contact.is_empty() else contact.position
	var trail = part(self,(hero.position+end)*.5,Vector3(.17 if big else .06,.17 if big else .06,max(.01,end.distance_to(hero.position))),"ffd091")
	if end.distance_to(hero.position)>.01: trail.look_at(end)
	var tw = create_tween()
	tw.tween_property(trail,"scale:x",.001,.13)
	tw.tween_callback(trail.queue_free)
	if not contact.is_empty(): hit(end+dir*1.6,6.2 if big else 2.8,dir)
	cooldown = .95 if big else .28
	shake = max(shake,.07)
	arms[1].rotation.x = 1.65

func _input(e):
	if web and paused:
		if (e is InputEventMouseButton and e.pressed and e.button_index==1) or (e is InputEventKey and e.pressed and e.keycode==KEY_ENTER):
			pause_game(false)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if paused and e.keycode!=KEY_ESCAPE: return
		if bench>=0 and e.keycode not in [KEY_ESCAPE,KEY_R]: return
		match e.keycode:
			KEY_ESCAPE:
				pause_game(not paused)
				return
			KEY_R: get_tree().reload_current_scene()
			KEY_F:
				fly = not fly
				diving = false
			KEY_X:
				if fly and cooldown<=0: diving = true
			KEY_B:
				if bench<0:
					if count>0 or diving: result = "Reset with R before running the benchmark"
					else: bench = 0
			KEY_Q: if not paused: strike(true)
			KEY_E: if not paused: strike(false)
	if paused or bench>=0: return
	if e is InputEventMouseMotion:
		if skip_motion:
			skip_motion = false
			return
		yaw -= e.relative.x*.0023
		pitch = clamp(pitch-e.relative.y*.0023,-1.39,1.35)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==1 or e.button_index==2: strike(e.button_index==2)

func held(key): return float(Input.is_physical_key_pressed(key))
func _physics_process(dt):
	if paused or bench>=0: return
	var direction = Basis(Vector3.UP,yaw).x*(held(KEY_D)-held(KEY_A)) + (aim() if fly else -Basis(Vector3.UP,yaw).z)*(held(KEY_W)-held(KEY_S))
	var fast = held(KEY_SHIFT)>0
	if fly: direction.y += held(KEY_SPACE)-held(KEY_C)
	var vel = direction.limit_length()*(44 if fast and fly else (16 if fly or fast else 7))
	if not fly: vel.y = hero.velocity.y-26*dt
	hero.velocity = hero.velocity.lerp(vel,min(1,dt*10))
	if not fly: hero.velocity.y = vel.y
	if diving: hero.velocity = Vector3.DOWN*55
	var speed = hero.velocity.length()
	hero.move_and_slide()
	if diving and (hero.get_slide_collision_count()>0 or hero.position.y<=1.05):
		diving = false
		hit(hero.position-Vector3.UP,9.5,Vector3.UP*.5)
		boom()
		shake = .34
		puff(hero.position)
		cooldown = 1.1
	elif fast and speed>21 and hero.get_slide_collision_count()>0 and cooldown<=0:
		var c = hero.get_slide_collision(0)
		hit(c.get_position(),4.5,-c.get_normal())
		cooldown = .18
	hero.position = hero.position.clamp(Vector3(-75,1,-80),Vector3(75,90,80))
	suit.rotation.y = yaw
	suit.rotation.x = lerp(suit.rotation.x,-1.16 if fly and fast and speed>10 else 0.0,dt*9)
	for i in 2:
		var stride = sin(clock*13+i*PI)*min(speed/7,1)*.65 if not fly else .15*(-1+2*i)
		legs[i].rotation.x = stride
		arms[i].rotation.x = lerp(arms[i].rotation.x,-stride-.24,dt*9)

func label_at(p,size,color):
	var l = Label.new()
	l.position = p
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	l.add_theme_color_override("font_outline_color",Color("101928"))
	l.add_theme_constant_override("outline_size",5)
	hud.add_child(l)
	return l

func ui():
	add_child(hud)
	label_at(Vector2(35,26),26,"fff1d8").text = "B R E A K F A L L    /    01"
	status = label_at(Vector2(36,65),17,"ffffff")
	info = label_at(Vector2(36,94),16,"ffcd89")
	message = label_at(Vector2(36,125),17,"ffffff")
	var controls = label_at(Vector2.ZERO,17,"ffffff")
	controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls.position = Vector2(35,get_viewport().get_visible_rect().size.y-76)
	controls.text = "WASD   Move     Shift   Boost     F   Flight     Space / C   Up / Down     Mouse   Look     X   Dive slam\nClick / E   Strike     Right click / Q   Heavy     B   Benchmark     R   Reset     Esc   Pause"
	var cross = label_at(Vector2.ZERO,24,"ffffff")
	cross.text = "+"
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cross.grow_vertical = Control.GROW_DIRECTION_BOTH

func audio():
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var data = PackedByteArray()
	data.resize(44100)
	var low = 0.0
	for i in 22050:
		var t = i/22050.0
		low = low*.85+randf_range(-.15,.15)
		data.encode_s16(i*2,int(clamp((sin(330*t+10*log(1+70*t))*.52+low*2.2)*exp(-5*t),-.95,.95)*29000))
	stream.data = data
	for i in 4:
		var s = AudioStreamPlayer.new()
		add_child(s)
		s.stream = stream
		s.volume_db = -9
		sounds.append(s)

func boom():
	if DisplayServer.get_name()=="headless": return
	var s = sounds.pop_front()
	s.pitch_scale = randf_range(.72,1.08)
	s.play()
	sounds.append(s)

func simulate(dt):
	for i in range(moving.size()-1,-1,-1):
		var entry = moving[i]
		var b = entry[0]
		entry[1] -= dt*22
		b.position.y += entry[1]*dt
		b.position += entry[2]*dt*1.2
		b.rotation.z += dt*.18
		if b.position.y<=2:
			moving.remove_at(i)
			rubble(b.position,entry[2])
			puff(b.position)
			b.queue_free()
			if shake<.04:
				boom()
				shake = .13
	for i in range(dust.size()-1,-1,-1):
		var cloud = dust[i]
		cloud.position.y += dt*2.1
		cloud.pixel_size += dt*.19
		cloud.modulate.a -= dt*.37
		if cloud.modulate.a<=0:
			dust.remove_at(i)
			cloud.queue_free()

func _process(dt):
	if web and not paused:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: captured = true
		elif captured: pause_game(true)
	if paused:
		message.text = "CLICK TO FLY     /     Mouse to look" if web else "PAUSED     /     Esc to resume"
		return
	clock += dt
	cooldown = max(0,cooldown-dt)
	shake = max(0,shake-dt)
	simulate(dt)
	var pivot = hero.position+Vector3.UP*.64
	var eye = pivot-aim()*5.25+Basis(Vector3.UP,yaw).x*.78
	var obstruction = ray(pivot,eye)
	if not obstruction.is_empty(): eye = obstruction.position+obstruction.normal*.22
	cam.position = eye+Vector3(randf_range(-1,1),randf_range(-1,1),0)*shake*.42
	cam.rotation = Vector3(pitch,yaw,0)
	var fps = Engine.get_frames_per_second()
	if Engine.get_process_frames()%60==0 and clock>2:
		quality = clamp(quality+(-.08 if fps<48 else (.025 if fps>=58 else 0.0)),.62,1.0)
	var scale_target = min(1.0,(1440.0 if web else 1920.0)/max(1,get_window().size.x))*quality
	if abs(get_viewport().scaling_3d_scale-scale_target)>.005:
		get_viewport().scaling_3d_scale = scale_target
	status.text = "PORT MERIDIAN    /    %s     •     %d km/h     •     %d FPS" % ["FLIGHT" if fly else "GROUND",hero.velocity.length()*3.6,fps]
	info.text = "%d / %d sections down     •     %s" % [count,total,"READY" if cooldown<=0 else "CHARGING"]
	message.text = result
	if bench>=0: benchmark(dt)

func benchmark(dt):
	var old = bench
	bench += dt
	hero.position = Vector3(-4,15,0)
	hero.velocity = Vector3.ZERO
	yaw = -PI/2-atan2(36.0*clamp((7-bench)/4,-1,1),22.0)
	pitch = -.25
	message.text = "COLLAPSE TEST     /     %d s" % ceil(16-bench)
	if bench>2: samples.append(dt)
	for i in 3:
		var when = 3+i*4
		if old<when and bench>=when:
			hit(Vector3(18,2,36-i*36),9.1,Vector3.LEFT)
	if bench>=16:
		samples.sort()
		var avg = samples.size()/samples.reduce(func(a,b):return a+b,0.0)
		result = "Test complete   /   %.1f average FPS   /   %.1f ms p99 frame   /   R to reset" % [avg,1000*samples[int(samples.size()*.99)]]
		print(result)
		bench = -1
		if "--stress" in OS.get_cmdline_user_args():
			assert(count==180)
			assert(moving.is_empty())
			print("PASS benchmark sequence: ",count)
			get_tree().quit()

func test():
	await get_tree().physics_frame
	await get_tree().process_frame
	assert(total==360)
	assert(cars.size()==24)
	var car_test = cars[0]
	hit(car_test.position,1,Vector3.UP)
	assert(not car_test.freeze)
	assert(templates.values()[0].get_aabb().size.x>5)
	assert(find_children("*","MultiMeshInstance3D",true,false).size()>5)
	assert(not ray(Vector3(0,3,0),Vector3(20,3,0)).is_empty())
	var local = hit(Vector3(-9,2,0),2.8,Vector3.LEFT)
	assert(local>0 and local<blocks[1].size())
	assert(blocks[0].size()==54)
	var n = hit(Vector3(18,2,0),9.1,Vector3.LEFT)
	assert(n==45 and blocks[4].is_empty() and moving.size()>0)
	for i in 240: simulate(1.0/60)
	assert(moving.is_empty() and debris.size()>0)
	print("PASS local damage, isolation, complete collapse, rubble: ",count,"/",total)
	for x in [-18,18]:
		for z in [-36,0,36]:
			hit(Vector3(x,2,z),9.1,Vector3.FORWARD)
			for i in 270: simulate(1.0/60)
			await get_tree().physics_frame
	assert(count==total and moving.is_empty() and debris.size()==320)
	assert(dust.is_empty())
	print("PASS all towers, capped debris: ",debris.size())
	for i in 4: await get_tree().physics_frame
	get_tree().quit()

func controls_test():
	for i in 5: await get_tree().physics_frame
	var start = hero.position
	strike(false)
	assert(count>0 and count<10)
	print("PASS spawn camera and focused strike: ",count)
	var before = count
	for key in [KEY_W,KEY_SHIFT]:
		var press = InputEventKey.new()
		press.physical_keycode = key
		press.pressed = true
		Input.parse_input_event(press)
	for i in 75: await get_tree().physics_frame
	assert(start.distance_to(hero.position)>10)
	assert(count>before)
	print("PASS boost through facade: ",count)
	for key in [KEY_W,KEY_SHIFT]:
		var release = InputEventKey.new()
		release.physical_keycode = key
		Input.parse_input_event(release)
	hero.position = Vector3(-18,52,36)
	hero.velocity = Vector3.ZERO
	cooldown = 0
	diving = true
	before = count
	for i in 70: await get_tree().physics_frame
	assert(not diving and count>before)
	print("PASS dive slam: ",count)
	get_tree().quit()
