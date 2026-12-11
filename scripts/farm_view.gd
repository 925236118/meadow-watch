extends Control
## Storybook landscape and live interaction overlay. Positions use shared map units.
signal plot_clicked(index: int)
signal tree_clicked(index: int)
signal place_clicked(place: String)
signal hovered(text: String)
signal hover_info(text: String, point: Vector2, available: bool)
var selected_seed: int = 0
var hover_active: bool = false
var state: RefCounted
var selected: int = -1
var tool: String = "auto"
var time: float = 0.0
var textures: Dictionary = {}
const LANDSCAPE = preload("res://scenes/farm_landscape.tscn")
const Builder = preload("res://scripts/builder.gd")
const ACTOR_SHEETS := {
	"farmer": preload("res://assets/animal_cast/farmer.png"),
	"wang": preload("res://assets/animal_cast/wang.png"),
	"lin": preload("res://assets/animal_cast/lin.png"),
	"ahe": preload("res://assets/animal_cast/ahe.png"),
	"mei": preload("res://assets/animal_cast/mei.png")
}
const CROP_ART = ["carrot","cabbage","corn","pumpkin","eggplant","wheat","turnip","cucumber"]
const WALK_POINTS: Array[Vector2] = [Vector2(102,72),Vector2(102,112),Vector2(102,160),Vector2(142,160),Vector2(190,160)]
var actor_feet: Vector2 = Vector2(102,112)
var actor_node: int = 1
var actor_goal: int = 1
var actor_next: int = 1
var actor_wait: float = 2.0
var actor_direction: int = 0
var actor_walking: bool = false
var ambient_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var font: Font = preload("res://assets/fonts/NotoSansCJKsc-Regular.otf")
const SCALE: float = 3.0
const FARM: Vector2 = Vector2(110,72)
const POND: Rect2 = Rect2(12,96,80,64)
const EVIDENCE: Array[Rect2] = [Rect2(76,136,13,12),Rect2(245,59,13,12),Rect2(211,162,13,12)]
const MINE: Rect2 = Rect2(244,20,56,56)
const MAILBOX: Rect2 = Rect2(89,34,15,26)
const HOME: Rect2=Rect2(102,3,62,65)
const FOREST: Array[Vector2]=[Vector2(8,4),Vector2(41,10),Vector2(8,51),Vector2(44,52)]

func _ready() -> void:
	var landscape := _landscape_scene().instantiate() as Node2D
	var ground := landscape.get_node("Ground") as Sprite2D
	landscape.scale = Vector2(960,552) / ground.texture.get_size()
	landscape.show_behind_parent = true
	add_child(landscape)
	ambient_rng.randomize()
	mouse_entered.connect(func() -> void: hover_active=true)
	mouse_exited.connect(func() -> void:
		hover_active=false;selected=-1;mouse_default_cursor_shape=Control.CURSOR_ARROW
		hover_info.emit("",Vector2.ZERO,true))
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for key in ["tree","stump","evidence","hen","soil","flowers","lamp","glasshouse","mill","monument"] + CROP_ART:
		textures[key] = load("res://assets/landscape/%s.png" % key)

func _landscape_scene() -> PackedScene:
	return LANDSCAPE

func _process(delta: float) -> void:
	time += delta
	_advance_actor(delta)
	queue_redraw()

func _advance_actor(delta: float) -> void:
	if actor_wait>0:
		actor_wait-=delta;actor_walking=false
		return
	if actor_node==actor_goal and not actor_walking:
		var options: Array[int]=[]
		for i: int in range(WALK_POINTS.size()):
			if i!=actor_node: options.append(i)
		actor_goal=options[ambient_rng.randi_range(0,options.size()-1)]
		actor_next=actor_node+(1 if actor_goal>actor_node else -1)
	var destination: Vector2=WALK_POINTS[actor_next]
	var direction: Vector2=destination-actor_feet
	actor_direction=(3 if direction.x>0 else 2) if absf(direction.x)>absf(direction.y) else (0 if direction.y>0 else 1)
	actor_walking=true
	actor_feet=actor_feet.move_toward(destination,18.0*delta)
	if actor_feet==destination:
		actor_node=actor_next
		if actor_node==actor_goal:
			actor_walking=false;actor_wait=ambient_rng.randf_range(2.0,4.0)
		else: actor_next=actor_node+(1 if actor_goal>actor_node else -1)

func illustration(key: String, bounds: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect(textures[key],Rect2(bounds.position*SCALE,bounds.size*SCALE),false,tint)

func draw_person(key: String, feet: Vector2, direction: int, frame: int) -> void:
	var sheet: Texture2D = ACTOR_SHEETS[key]
	var cell := sheet.get_size()/4.0
	# Square cels share a foot anchor at pixel (128, 244).
	var bounds := Rect2((feet-Vector2(14,26.6875))*SCALE,Vector2(28,28)*SCALE)
	draw_texture_rect_region(sheet,bounds,Rect2(Vector2(frame,direction)*cell,cell))

func text_at(caption: String, pos: Vector2, color := Color("384e3b"), size: int = 14) -> void:
	draw_string_outline(font,pos*SCALE,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("edf0ce"))
	draw_string(font,pos*SCALE,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func site_decor(site: String, pos: Vector2) -> void:
	if Builder.has_work(state,site,"flowers"):
		illustration("flowers",Rect2(pos,Vector2(13,8)))
	if Builder.has_work(state,site,"lamps"):
		illustration("lamp",Rect2(pos+Vector2(14,-4),Vector2(8,12)))

func _draw() -> void:
	if textures.is_empty() or state == null: return
	for i in range(5):
		var start := Vector2(29+i*10,115+(i*7)%27)*SCALE
		draw_line(start,start+Vector2(5+i,0)*SCALE,Color(.82,.94,.84,.3+.2*sin(time+i)),1.4,true)
	var unread: int=state.Village.unread(state)
	if unread>0:
		draw_circle(Vector2(99,36)*SCALE,7.5,Color("aa6f58"),true,-1,true)
		draw_string(font,Vector2(97.8,37.5)*SCALE,str(unread),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff1ce"))
	if state.event=="封锁矿洞":
		draw_line(Vector2(261,60)*SCALE,Vector2(284,57)*SCALE,Color("bd7359"),5,true)
	for i: int in range(state.chickens):
		var hen_pos := Vector2(245+i%2*21+sin(time*.8+i)*2,133+i/2*11+cos(time+i))
		illustration("hen",Rect2(hen_pos,Vector2(14,13)))
	for i: int in range(FOREST.size()):
		var pos := FOREST[i]
		if state.day>=state.tree_ready_days[i]:
			illustration("tree",Rect2(pos,Vector2(32,34)))
		else:
			illustration("stump",Rect2(pos+Vector2(8,20),Vector2(16,14)))
			text_at("%d天"%(state.tree_ready_days[i]-state.day),pos+Vector2(10,34))
	for i: int in range(24):
		_draw_plot(i)
	if state.scarecrow:
		draw_line(Vector2(656,240),Vector2(656,299),Color("917a58"),5,true)
		draw_line(Vector2(634,261),Vector2(677,264),Color("9f8e6d"),6,true)
		draw_circle(Vector2(656,243),11,Color("e7c78e"),true,-1,true)
		draw_line(Vector2(642,238),Vector2(669,238),Color("b49a65"),5,true)
	site_decor("pond",Vector2(57,153))
	site_decor("mine",Vector2(282,66))
	site_decor("coop",Vector2(283,130))
	site_decor("forest",Vector2(45,77))
	site_decor("home",Vector2(154,59))
	draw_person("farmer",actor_feet,actor_direction,int(time*5)%4 if actor_walking else 0)
	text_at("木材林",Vector2(30,88))
	text_at("农舍 · 厨房",Vector2(118,69))
	text_at("旧矿洞",Vector2(267,78))
	text_at("鱼塘",Vector2(42,164))
	text_at("鸡舍 · %d/4"%state.chickens,Vector2(260,143))
	text_at("去村庄 →",Vector2(126,177))
	for spot: Rect2 in EVIDENCE:
		illustration("evidence",spot)
	draw_weather()

func _evidence_at(p: Vector2) -> int:
	for i in range(EVIDENCE.size()):
		if EVIDENCE[i].has_point(p): return i
	return -1

func _draw_plot(i: int) -> void:
	var p: Dictionary=state.plots[i]
	var pos := FARM+Vector2(i%6*16,i/6*16)
	var bounds := Rect2(pos*SCALE+Vector2.ONE,Vector2(46,46))
	if p.tilled:
		illustration("soil",Rect2(pos,Vector2(16,16)),Color("c3b8a8") if state.is_moist(p) else Color.WHITE)
	else:
		draw_rect(bounds,Color(.45,.57,.33,.22),false,1,true)
	if p.crop>=0:
		var progress := clampf(float(p.growth)/state.growth_target(p),0,1)
		if progress<.45 and not p.get("regrowing",false):
			var center := (pos+Vector2(8,10))*SCALE
			draw_line(center,center+Vector2(0,-8),Color("789762"),2,true)
			draw_set_transform(center+Vector2(-3.2,-7),.45,Vector2(1,.5))
			draw_circle(Vector2.ZERO,5,Color("85a170"),true,-1,true)
			draw_set_transform(center+Vector2(3,-9),-.65,Vector2(1,.5))
			draw_circle(Vector2.ZERO,5,Color("719465"),true,-1,true)
			draw_set_transform(Vector2.ZERO)
		else:
			var side := lerpf(10,17,progress)
			illustration(CROP_ART[p.crop],Rect2(pos+Vector2(8-side/2,15-side),Vector2.ONE*side))
		if progress>=1.0:
			draw_circle((pos+Vector2(13,2))*SCALE,2.5+sin(time*2)*.55,Color("fff0ac"),true,-1,true)
		elif state.is_moist(p):
			draw_circle((pos+Vector2(14,14))*SCALE,2.3,Color("9bc8be"),true,-1,true)
	if selected==i:
		draw_rect(bounds,Color("fcf1c0"),false,2,true)

func draw_weather() -> void:
	if state.weather=="小雨":
		draw_rect(Rect2(0,0,960,552),Color(.2,.38,.42,.08))
		for i in range(43):
			var rain := Vector2((i*83)%960,fmod(time*185+i*43,552))
			draw_line(rain,rain+Vector2(-3,10),Color(.8,.9,.87,.42),1,true)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		hover_active=true
		update_hover(e.position)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position/SCALE
		var tile: int = _plot_at(p)
		var tree: int=_tree_at(p)
		var lead := _evidence_at(p)
		if lead>=0: place_clicked.emit("clue_%d"%lead)
		elif tile >= 0: plot_clicked.emit(tile)
		elif tree>=0: tree_clicked.emit(tree)
		elif POND.has_point(p): place_clicked.emit("fish")
		elif MINE.has_point(p): place_clicked.emit("mine")
		elif MAILBOX.has_point(p): place_clicked.emit("mailbox")
		elif HOME.has_point(p): place_clicked.emit("cook")
		elif Rect2(235,82,78,80).has_point(p): place_clicked.emit("feed")
		elif p.y > 158: place_clicked.emit("village")
		accept_event()

func update_hover(point: Vector2) -> void:
	if not hover_active: return
	var p: Vector2=point/SCALE
	selected=_plot_at(p)
	var action: String=""
	var title: String=""
	var extra: String=""
	var reason: String=""
	var tree: int=_tree_at(p)
	var lead := _evidence_at(p)
	if lead>=0:
		action="investigate";title=["河岸采样瓶","矿洞运单","村口契据"][lead];extra="翻阅此处线索路线与调查条件"
	elif tree>=0:
		action="chop";title="木材林 · 砍伐";extra="获得木材 ×3 · 用于升级 / 出售"
		if state.day<state.tree_ready_days[tree]: reason="正在恢复，第 %d 天可再次砍伐"%state.tree_ready_days[tree]
	elif selected>=0:
		action=state.suggest_action(selected) if tool=="auto" else tool
		var tile: Dictionary=state.plots[selected]
		title="农田 · "+{"till":"开垦","plant":"播种","water":"浇水","harvest":"收获"}.get(action,action)
		if tile.crop>=0:
			var crop: Dictionary=state.CROPS[tile.crop]
			extra="%s · %s %d/%d 天 · %s"%[crop.name,"再熟" if tile.get("regrowing",false) else "生长",tile.growth,state.growth_target(tile),"湿润" if state.is_moist(tile) else "需浇水"]
			if crop.get("moisture_days",1)>1: extra+="（可保湿两天）"
		match action:
			"till":
				if tile.tilled: reason="已经开垦，请播种或照料作物"
			"plant":
				extra="%s种子 ×1（持有 %d）"%[state.CROPS[selected_seed].name,state.seeds[selected_seed]]
				if not tile.tilled: reason="需要先开垦土地"
				elif tile.crop>=0: reason="已有作物，请先收获"
				elif state.seeds[selected_seed]<=0: reason="种子不足，去杂货铺补充"
			"water":
				if tile.crop<0: reason="这里没有作物，请先播种"
				elif state.is_moist(tile): reason="土壤仍湿润，今天不用浇水"
				elif tile.growth>=state.growth_target(tile): reason="已经成熟，请收获"
			"harvest":
				if tile.crop<0: reason="这里没有可收获的作物"
				elif tile.growth<state.growth_target(tile): reason="尚未成熟，浇水后跨天生长"
	elif POND.has_point(p):
		action="fish";title="水塘 · 钓鱼";extra="材料：无需材料"
		if state.Village.closed(state,"fish"): reason="鱼塘正在清洁，日期见信箱"
		elif state.Village.boost(state,"fish")>0: extra+=" · 繁殖期产量 +2"
	elif MINE.has_point(p):
		action="mine";title="矿洞 · 挖矿";extra="材料：无需材料"
		if state.event=="封锁矿洞": reason="矿洞已封锁，先调查矿洞线索"
		elif state.Village.closed(state,"mine"): reason="矿洞正在修缮，日期见信箱"
		elif state.Village.boost(state,"mine")>0: extra+=" · 新矿脉产量 +2"
	elif MAILBOX.has_point(p):
		action="mailbox";title="信箱 · 阅读信件";extra="未读 %d 封 · 阅读 0 AP"%state.Village.unread(state)
	elif HOME.has_point(p):
		action="cook";title="田园小屋 · 烹饪"
		extra="材料：鲜鱼 ×1 或同种作物 ×2"
		var ingredient: bool=state.inventory.fish>0
		for i: int in range(state.CROPS.size()): ingredient=ingredient or state.inventory[str(i)]>=2
		if state.cooked: reason="今天已经烹饪过"
		elif not ingredient: reason="食材不足（鲜鱼持有 %d）"%state.inventory.fish
	elif Rect2(235,82,78,80).has_point(p):
		action="feed";title="动物小院 · 饲养";extra="饲料费：4 金币（持有 %d）"%state.gold
		if state.chickens==0:
			action="chickens";title="动物小院 · 购买小鸡";extra="当前 0/4 只 · 点击打开小鸡商店"
		elif state.fed: reason="今天已经喂养并收集鸡蛋"
		elif state.gold<4: reason="金币不足以购买饲料"
	elif p.y>158:
		action="villagers";title="村口 · 村民与互助";extra="打开村民面板：0 AP\n全村前三次聊天免费，每人每天一次对话好感"
	if action.is_empty():
		mouse_default_cursor_shape=Control.CURSOR_ARROW
		hover_info.emit("",point,true);return
	if not state.outcome.is_empty(): reason="故事已结束"
	elif action not in ["investigate","villagers","mailbox"] and state.ap<state.cost(action):
		reason="AP 不足，可用 Ctrl+Z 撤回"
	var text: String=title+"\n"
	if action not in ["investigate","villagers","mailbox"]: text+="消耗：%d AP（当前 %d / %d）\n"%[state.cost(action),state.ap,state.max_ap]
	if extra.is_empty(): extra="材料：无需材料"
	text+=extra+"\n"+("点击执行" if reason.is_empty() else reason)
	mouse_default_cursor_shape=(Control.CURSOR_CROSS if selected>=0 else Control.CURSOR_POINTING_HAND) if reason.is_empty() else Control.CURSOR_FORBIDDEN
	hovered.emit(title)
	hover_info.emit(text,point,reason.is_empty())

func _tree_at(p: Vector2) -> int:
	for i: int in range(FOREST.size()):
		if Rect2(FOREST[i],Vector2(32,32)).has_point(p): return i
	return -1

func _plot_at(p: Vector2) -> int:
	if not Rect2(FARM,Vector2(96,64)).has_point(p): return -1
	var tile: Vector2i = Vector2i((p-FARM)/16)
	return tile.y*6+tile.x
