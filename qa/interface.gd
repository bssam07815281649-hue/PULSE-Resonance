extends SceneTree
var g
var errors=0
var count=0

func expect(condition,context):
	count+=1
	if not condition:
		errors+=1
		push_error(context)

func render():
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func button(key):
	for b in g.buttons:
		if b.action==key:return b.rect.get_center()
	return Vector2(-100,-100)

func touch(pos,down):
	var ev=InputEventScreenTouch.new()
	ev.position=pos
	ev.pressed=down
	g._input(ev)

func tap(key):
	var pos=button(key)
	expect(pos.x>=0,"Missing button "+key+" on "+g.state)
	touch(pos,true)
	touch(pos,false)
	await render()

func _initialize():call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	g.profile_path="user://qa-"+str(Time.get_ticks_usec())+".json"
	root.add_child(g)
	await process_frame
	g.data.sound=false
	g.data.music=0
	await render()
	touch(Vector2(200,320),true)
	touch(Vector2(200,320),false)
	for i in range(90):g._process(1./60)
	expect(g.state=="menu","Intro impact and transition")
	await render()
	var p=button("stage_pick:4")
	touch(p,true)
	var motion=InputEventScreenDrag.new()
	motion.position=p-Vector2(460,0)
	g._input(motion)
	touch(motion.position,false)
	expect(g.offset>2 and g.selected_stage==1,"Drag scrolls without accidental selection")
	g.rail_velocity=0
	await render()
	await tap("stage_pick:7")
	await tap("stage_start")
	expect(g.state=="game" and g.selected_stage==7,"Start selected stage")
	await tap("pause")
	await tap("setup")
	await tap("settings")
	for i in range(4):
		await tap("theme")
		expect(g.art.theme_id==g.data.theme,"Theme propagation")
	await tap("toggle:arabic")
	expect(not g.data.arabic,"English")
	await tap("back")
	await tap("back")
	expect(g.state=="pause","Tools return to pause")
	await tap("resume")
	g._notification(g.NOTIFICATION_APPLICATION_PAUSED)
	expect(g.state=="pause","Background pauses round")
	g._notification(g.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(g.state=="game","Android back resumes from pause")
	for index in range(4):
		g.data.powers=[index]
		g.used=[]
		await render()
		await tap("power:"+str(index))
		expect(not g.buttons.any(func(b):return b.action=="power:"+str(index)),"Power is consumed")
	g.data.gems=2000
	g.go("shop")
	g.gallery=2
	await render()
	await tap("buy")
	expect(g.data.orb==2 and 2 in g.data.owned,"Buy and equip")
	g.go("lab")
	await render()
	await tap("up:0")
	expect(g.data.up[0]==1,"Lab purchase")
	g.go("missions")
	g.data.week_hits=200
	await render()
	await tap("claim:4")
	expect(g.data.week_claim,"Weekly mission claim")
	g.go("confirm_reset")
	await render()
	await tap("erase")
	expect(g.data.gems==0 and g.data.owned==[0],"Confirmed reset")
	g.data.sound=false
	g.data.music=0
	g.start_game("training",0,1,true)
	g.data.stars["1:5"]=3
	expect(g.secret_available(1) and not g.secret_available(2),"Secret stage discovery")
	for lang in [true,false]:
		g.data.arabic=lang
		for page in ["pause","setup","special","missions","stats","leaderboard","achievements","difficulty","training","journey","lab","powers","modes","result"]:
			g.go(page)
			await render()
			for i in range(g.buttons.size()):
				var b=g.buttons[i]
				expect(Rect2(Vector2.ZERO,g.size_screen()).encloses(b.rect),"Button bounds "+page+"/"+b.action)
				for j in range(i):
					expect(not b.rect.intersects(g.buttons[j].rect),"Overlapping controls on "+page)
		for orb in range(20):
			g.gallery=orb
			g.go("shop")
			await render()
			expect(g.art.core.visible and g.art.core.material.get_shader_parameter("mineral")==float(orb),"Gallery preview")
	g.start_game("training",0,1,true)
	# Timing uses rendered frames and includes the frame cap and software GL.
	var samples=[]
	for i in range(200):
		var before=Time.get_ticks_usec()
		await process_frame
		if i>=20:samples.append((Time.get_ticks_usec()-before)/1000.)
	var total=0.
	for elapsed in samples:total+=elapsed
	samples.sort()
	print("Viewport ",root.size," | frames ",samples.size()," | mean FPS ",snappedf(1000.*samples.size()/total,.1)," | p95 ms ",snappedf(samples[int(samples.size()*.95)],.1))
	print("UI checks: ",count," | failures: ",errors)
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(g.profile_path+suffix):DirAccess.remove_absolute(g.profile_path+suffix)
	g.free()
	quit(1 if errors else 0)
