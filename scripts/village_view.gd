extends "res://scripts/farm_view.gd"
## The village is a second map scene; movement never touches simulation RNG or AP.
signal person_clicked(index: int)
const VILLAGE_LANDSCAPE = preload("res://scenes/village_landscape.tscn")
const ROUTE: Array[Vector2]=[Vector2(81,68),Vector2(156,68),Vector2(223,68),Vector2(223,146),Vector2(156,146),Vector2(81,146)]
const SHOP: Rect2=Rect2(234,13,55,60)
const POST: Rect2=Rect2(31,13,57,60)
const POST_BOX: Rect2=Rect2(36,50,8,14)
const POST_WALK: Rect2=Rect2(49,61,25,9)
const BOARD: Rect2=Rect2(139,25,35,34)
const EXIT: Rect2=Rect2(11,149,65,26)
const TAVERN: Rect2=Rect2(242,66,64,64)
const HOMES: Array[Rect2] = [Rect2(10,70,43,52),Rect2(95,25,36,39),Rect2(182,28,39,36),Rect2(254,123,42,38)]
const PEOPLE_ART = ["wang","lin","ahe","mei"]
const WORKSHOP := Rect2(91,94,33,33)
const CARPENTER = preload("res://assets/landscape/carpenter.png")
var actors: Array[Dictionary]=[]
var paused: bool=false
var hovered_person: int=-1

func _landscape_scene() -> PackedScene:
	return VILLAGE_LANDSCAPE

func _ready() -> void:
	super._ready()
	for i: int in range(4):
		var node: int=i%ROUTE.size()
		actors.append({"feet":ROUTE[node],"node":node,"next":(node+1)%ROUTE.size(),"wait":float(i)*0.7,"direction":0,"walking":false})

func _process(delta: float) -> void:
	if not visible: return
	time+=delta
	if not paused: _advance_villagers(delta)
	if hover_active and not paused: update_hover(get_local_mouse_position())
	queue_redraw()

func _advance_villagers(delta: float) -> void:
	for i: int in range(actors.size()):
		var a: Dictionary=actors[i]
		if a.wait>0: a.wait-=delta;a.walking=false;continue
		var goal: Vector2=ROUTE[int(a.next)]
		var offset: Vector2=goal-Vector2(a.feet)
		a.direction=(3 if offset.x>0 else 2) if absf(offset.x)>absf(offset.y) else (0 if offset.y>0 else 1)
		a.walking=true;a.feet=Vector2(a.feet).move_toward(goal,(12.0+i)*delta)
		if a.feet==goal:
			a.node=a.next;a.next=(int(a.node)+1)%ROUTE.size()
			a.wait=ambient_rng.randf_range(1.5,4.0);a.walking=false
			# Weather and local happenings change where villagers like to linger.
			if state.weather=="小雨" and a.node in [0,1,2]: a.wait+=5.0
			if not state.village.active.is_empty() and a.node==1: a.wait+=4.0

func _person_at(p: Vector2) -> int:
	for i: int in range(actors.size()-1,-1,-1):
		if Rect2(Vector2(actors[i].feet)-Vector2(8,19),Vector2(16,22)).has_point(p): return i
	return -1

func _home_at(p: Vector2) -> int:
	for i in range(HOMES.size()):
		if HOMES[i].has_point(p): return i
	return -1

func _draw() -> void:
	if textures.is_empty() or state==null: return
	var frame_size := CARPENTER.get_size()/Vector2(2,1)
	draw_texture_rect_region(CARPENTER,Rect2(Vector2(91,94)*SCALE,Vector2(25,25)*SCALE),Rect2(Vector2(int(time*1.1)%2,0)*frame_size,frame_size))
	site_decor("post",Vector2(57,68))
	site_decor("shop",Vector2(243,66))
	site_decor("tavern",Vector2(275,125))
	site_decor("board",Vector2(161,54))
	if Builder.has_work(state,"village","glasshouse"):
		illustration("glasshouse",Rect2(129,148,29,22))
	if Builder.has_work(state,"village","mill"):
		illustration("mill",Rect2(178,143,30,34))
	if Builder.has_work(state,"village","monument"):
		illustration("monument",Rect2(151,102,21,32))
	if Builder.has_work(state,"village","garden"):
		for x in range(75,230,12):
			illustration("flowers",Rect2(x,151+sin(x)*2,11,7))
	if Builder.has_work(state,"village","lanterns"):
		for x in range(65,245,20):
			illustration("lamp",Rect2(x,146,7,10))
	for i in range(HOMES.size()):
		var house: Rect2=HOMES[i]
		text_at(["王伯的钟屋","小林的报舍","阿禾的苗圃","梅姨的小院"][i],Vector2(house.position.x+3,house.end.y+4),Color("465a45"),13)
	text_at("村庄邮局",Vector2(44,75))
	text_at("杂货铺",Vector2(252,75))
	text_at("公告栏",Vector2(147,63))
	text_at("酒馆",Vector2(264,134))
	text_at("营造商人",Vector2(97,132))
	text_at("← 返回农场",Vector2(17,165),Color("405740"),16)
	# Draw in depth order so a villager in front covers the one behind.
	var order: Array[int]=[0,1,2,3]
	order.sort_custom(func(a: int,b: int) -> bool: return actors[a].feet.y<actors[b].feet.y)
	for i: int in order:
		var a: Dictionary=actors[i];var p: Dictionary=state.Village.PEOPLE[i]
		var feet: Vector2=Vector2(a.feet).round();var frame: int=int(time*6)%4 if a.walking else 0
		draw_person(PEOPLE_ART[i],feet,int(a.direction),frame)
		var bond: Dictionary=state.village.people[p.id]
		var badge: String="♥" if bond.talk_day!=state.day else ""
		var request: Dictionary=state.village.request
		if not request.is_empty() and request.npc==p.id and not request.done: badge="!"
		if i==2 and not state.Village.next_unknown(state).is_empty(): badge="?"
		if not badge.is_empty(): text_at(badge,feet-Vector2(3,25),Color("996948"),15)
		text_at(p.name.split(" · ")[0],feet+Vector2(-5,7),Color("41553e"),13)
		if hovered_person==i: draw_arc(feet*SCALE,22,0,TAU,24,Color("fff0ac"),2)
	draw_weather()

func _gui_input(e: InputEvent) -> void:
	if paused: return
	if e is InputEventMouseMotion: hover_active=true;update_hover(e.position)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var p: Vector2=e.position/SCALE;var person: int=_person_at(p)
		if person>=0: person_clicked.emit(person)
		elif _home_at(p)>=0: person_clicked.emit(_home_at(p))
		elif WORKSHOP.has_point(p): place_clicked.emit("builder")
		elif SHOP.has_point(p): place_clicked.emit("shop")
		elif POST.has_point(p) or POST_BOX.has_point(p) or POST_WALK.has_point(p): place_clicked.emit("mailbox")
		elif BOARD.has_point(p): place_clicked.emit("noticeboard")
		elif TAVERN.has_point(p): place_clicked.emit("tavern")
		elif EXIT.has_point(p): place_clicked.emit("farm")
		accept_event()

func update_hover(point: Vector2) -> void:
	if not hover_active or state==null: return
	var p: Vector2=point/SCALE;hovered_person=_person_at(p)
	var label: String=""
	if hovered_person>=0:
		var person: Dictionary=state.Village.PEOPLE[hovered_person]
		var bond: Dictionary=state.village.people[person.id]
		label=person.name+"\n点击打开对话、赠礼与互助\n聊天："+("免费" if state.Village.talk_cost(state)==0 else "1 AP")
		label+="\n"+("今天对话好感已获得" if bond.talk_day==state.day else "首次对话可获 +0.25 星")
	elif _home_at(p)>=0: label=state.Village.PEOPLE[_home_at(p)].name+"的小屋\n拜访住户、对话与任务"
	elif WORKSHOP.has_point(p): label="营造商人\n查看建筑升级、装饰与村庄工程"
	elif SHOP.has_point(p): label="杂货铺\n种子、农具、食物、小鸡与消息\n打开商店：0 AP"
	elif POST.has_point(p) or POST_BOX.has_point(p) or POST_WALK.has_point(p): label="村庄邮局\n信箱 · 未读 %d 封\n阅读信件和领取附件：0 AP"%state.Village.unread(state)
	elif BOARD.has_point(p): label="公告栏\n订单、互助、天气与事件预告\n查看：0 AP"
	elif TAVERN.has_point(p): label="村庄酒馆\n喝一杯：1 AP\n随机 2～3 位村民好感 +0.25 星\n听到一条小道消息，独立于首次对话"
	elif EXIT.has_point(p): label="返回农场\n场景切换：0 AP"
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if not label.is_empty() else Control.CURSOR_ARROW
	hover_info.emit(label,point,true)
