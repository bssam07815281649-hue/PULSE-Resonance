extends Node2D

const Rules = preload("res://resonance_rules.gd")
const COLORS = [Color("#9ce6ff"),Color("#a4e9b2"),Color("#ffb68b"),Color("#e9a6dc"),Color("#b4a4ff")]
const WORLDS = ["ENERGY","GRAVITY","CHAOS","TIME","VOID"]
const AR_WORLDS = ["الطاقة","الجاذبية","الفوضى","الزمن","الفراغ"]
const BALLS = ["Pulse","Flame","Ice","Ghost","Sun","Void","Pearl","Jade","Ruby","Amber","Nova","Moon","Comet","Quartz","Aurora","Ocean","Solar","Nebula","Eclipse","Prism"]
const COSTS = [0,35,45,75,90,150,180,200,220,240,260,280,300,330,360,400,450,500,550,650]
const POWER_NAMES = ["الدرع","الإبطاء","توسيع الهدف","المضاعفة"]
var data = {"gems":0,"xp":0,"best":0,"unlock":[1,1,1,1,1],"stars":{},"secrets":[],"owned":[0],"orb":0,"orb_levels": [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],"up":[0,0,0],"difficulty":1,"powers":[0,1],"sound":true,"fx":true,"vibration":true,"arabic":true,"hits":0,"misses":0,"perfect":0,"bosses":0,"runs":0,"combo":0,"journeys":0,"day":"","week":"","daily_hits":0,"daily_combo":0,"daily_worlds":[],"daily_boss":0,"claimed":[],"daily_win":false,"weekly_win":false}
var selected_stage=1
var stage_page=0
var state="intro"
var clock=0.0
var fall=-1.0
var fall_y=0.0
var impact=-1.0
var world=0
var level=1
var mode="endless"
var practice=false
var training=0
var r
var shape=0
var next_shape=0
var morph=0.0
var transition=0.0
var ring_visual=1.0
var held=false
var held_time=0.0
var buttons=[]
var paths=[]
var waves=[]
var sparks=[]
var flash=0.0
var message=""
var message_time=0.0
var used=[]
var won=false
var reward=0
var result_stars=0
var journey_depth=0
var journey_life=4
var journey_bonus=0
var journey_width=1.0
var journey_kind="fight"
var shop_page=0
var audio_players=[]
var audio_index=0
var rng=RandomNumberGenerator.new()

func _ready():
	rng.randomize()
	load_save()
	for k in range(8):
		var raw=PackedVector2Array()
		var lengths=[0.0]
		var total=0.0
		for i in range(721):
			raw.append(raw_point(float(i)/720.0,k))
			if i>0:
				total+=raw[i].distance_to(raw[i-1])
				lengths.append(total)
		var normalized=PackedVector2Array()
		var j=1
		for i in range(361):
			var v=total*i/360.0
			while j<720 and lengths[j]<v:
				j+=1
			normalized.append(raw[j-1].lerp(raw[j],clampf((v-lengths[j-1])/maxf(0.000001,lengths[j]-lengths[j-1]),0,1)))
		paths.append(normalized)
	var bell=AudioStreamWAV.new()
	bell.format=AudioStreamWAV.FORMAT_16_BITS
	bell.mix_rate=22050
	var pcm=PackedByteArray()
	pcm.resize(88200)
	for i in range(44100):
		var t=float(i)/22050.0
		var v=(sin(TAU*185*t)+0.4*sin(TAU*371.85*t)+0.18*sin(TAU*736.3*t))*exp(-t*3.5)*minf(t*150,1)*0.28
		pcm.encode_s16(i*2,int(v*32767))
	bell.data=pcm
	for i in range(8):
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.stream=bell
		audio_players.append(p)

func trn(en,ar):
	return ar if data.arabic else en

func load_save():
	if FileAccess.file_exists("user://resonance.json"):
		var f=FileAccess.open("user://resonance.json",FileAccess.READ)
		if f:
			var v=JSON.parse_string(f.get_as_text())
			if v is Dictionary:
				for k in data.keys():
					if v.has(k):
						data[k]=v[k]
	data.arabic=true
	reset_daily()

func save():
	var f=FileAccess.open("user://resonance.json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func reset_daily():
	var day=Time.get_date_string_from_system()
	var week=str(int(Time.get_unix_time_from_system()/604800))
	if data.day!=day:
		data.day=day
		data.daily_hits=0
		data.daily_combo=0
		data.daily_worlds=[]
		data.daily_boss=0
		data.claimed=[]
		data.daily_win=false
	if data.week!=week:
		data.week=week
		data.weekly_win=false

func sound(pitch=1.0):
	if data.sound and not audio_players.is_empty():
		var p=audio_players[audio_index%audio_players.size()]
		audio_index+=1
		p.pitch_scale=pitch
		p.play()

func vibrate(ms):
	if data.vibration and OS.has_feature("android"):
		Input.vibrate_handheld(ms)

func go(s):
	state=s
	held=false
	buttons.clear()
	queue_redraw()

func raw_point(t,k):
	var a=t*TAU
	if k==0:
		return Vector2.from_angle(a)
	if k==3:
		return Vector2(cos(a),sin(a)*0.72)
	if k==7:
		return Vector2(cos(a),sin(a*2)*0.58)
	var n=[4,4,3,4,6,4,10,4][k]
	var x=t*n
	var i=int(floor(x))
	var u=x-i
	var rot=-PI/4 if k==1 else -PI/2
	var p=Vector2.from_angle(i*TAU/n+rot)
	var q=Vector2.from_angle((i+1)*TAU/n+rot)
	if k==6:
		p*=0.54 if i%2 else 1.0
		q*=0.54 if (i+1)%2 else 1.0
	if k==1:
		p*=1.3
		q*=1.3
	return p.lerp(q,u)

func sample(t,k):
	var x=minf(359.999999,fposmod(t,1.0)*360)
	var i=int(x)
	return paths[k][i].lerp(paths[k][i+1],x-i)

func size_screen():
	return get_viewport_rect().size

func point(t,s=1.0):
	var z=size_screen()
	var radius=minf(z.x*0.435,z.y*0.32)
	return Vector2(z.x/2,z.y*0.49)+sample(t,shape).lerp(sample(t,next_shape),morph)*radius*s

func start_game(m,w=0,l=1,p=false):
	reset_daily()
	mode=m
	world=w
	level=l
	practice=p
	r=Rules.new()
	var d=int(data.difficulty)
	if m=="nightmare":
		d=4
	if m=="zen":
		d=0
	var seed_value=rng.randi()
	if m=="daily":
		seed_value=hash(data.day)
	if m=="weekly":
		seed_value=hash(data.week)
	r.configure(w,l,d,m,seed_value)
	if m=="journey":
		r.lives=journey_life
		r.width*=journey_width
		if journey_kind=="elite":
			r.goal=18
		if journey_kind=="boss":
			r.hp=180
			r.max_hp=180
	var orb=int(data.orb)
	r.width*=1+float(data.up[0])*0.03+(float(data.orb_levels[orb])-1)*0.025
	r.max_energy=100+float(data.up[1])*15
	r.energy=r.max_energy
	if orb==1:
		r.point_multiplier=1.15
	if orb==2:
		r.speed*=0.92
	if orb==3:
		r.shield=true
	if orb==4:
		r.width*=1.1
	shape=int((l-1)/4)%8 if m=="campaign" else 0
	next_shape=shape
	morph=0
	transition=0
	ring_visual=1
	used=[]
	waves=[]
	sparks=[]
	flash=0
	message=""
	r.set_rule(rule_for(0))
	go("game")

func rule_for(h):
	if mode=="training":
		return training
	var pool=Rules.ALL
	if mode=="campaign":
		return pool[(int((world*20+level-1)/5)+int(h/4))%mini(11,2+int((world*20+level-1)/8))]
	return pool[int(h/4)%pool.size()]

func effect(pos):
	if not data.fx:
		return
	for i in range(3):
		waves.append({"p":pos,"age":-i*0.09})
	for i in range(22):
		sparks.append({"p":pos,"v":Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(30,180),"age":0.0})

func feedback(s):
	if s=="":
		return
	message=s
	message_time=0.85
	if s=="MISS":
		flash=0.3
		sound(0.5)
		vibrate(45)
		if r.lives<=0:
			finish(false)
	else:
		sound(1.4+float(r.combo%12)*0.08)
		effect(point(r.active_t(),ring_visual))
		if s=="PERFECT":
			vibrate(12)

func play_tap():
	if transition>0:
		return
	var old_phase=r.phase
	var result=r.tap()
	feedback(result)
	if state!="game" or not result in ["GOOD","PERFECT"]:
		return
	if (r.max_hp>0 and r.hp==0) or (r.max_hp==0 and r.hits>=r.goal):
		finish(true)
		return
	if r.hits%10==0 and mode!="training":
		next_shape=(shape+1)%8
		transition=0.85
		r.score+=50
	if r.max_hp>0 and old_phase!=r.phase:
		r.set_rule(Rules.ALL[(world*2+r.phase+level)%11])
	elif r.hits%4==0 and mode!="training" and r.max_hp==0:
		r.set_rule(rule_for(r.hits))
	if r.hits%7==0 and not mode in ["training","zen","daily","weekly"]:
		r.event_name=["Fever","Freeze","Treasure","Rush"][r.rng.randi_range(0,3)]
		r.event_left=6

func finish(win):
	won=win
	result_stars=0 if not win else 3 if r.misses==0 else 2 if float(r.hits)/maxf(1,r.hits+r.misses)>=0.8 else 1
	reward=int((r.hits/2.0+(8 if win else 0)+r.bonus)*(1+float(data.up[2])*0.05)*(1.25 if data.orb==5 else 1.0))
	if practice or mode in ["zen","training"]:
		reward=0
	else:
		if win and mode=="daily" and not data.daily_win:
			data.daily_win=true
			reward+=30
		if win and mode=="weekly" and not data.weekly_win:
			data.weekly_win=true
			reward+=70
		if win and mode=="secret" and not world in data.secrets:
			data.secrets.append(world)
			reward+=20
		if win and mode=="campaign":
			data.unlock[world]=mini(20,maxi(int(data.unlock[world]),level+1))
			var key=str(world)+":"+str(level)
			data.stars[key]=maxi(int(data.stars.get(key,0)),result_stars)
		data.hits+=r.hits
		data.misses+=r.misses
		data.perfect+=r.perfect
		data.runs+=1
		data.best=maxi(int(data.best),r.score)
		data.combo=maxi(int(data.combo),r.best_combo)
		data.daily_hits+=r.hits
		data.daily_combo=maxi(int(data.daily_combo),r.best_combo)
		if r.hits>0 and not world in data.daily_worlds:
			data.daily_worlds.append(world)
		if win and r.max_hp>0:
			data.bosses+=1
			if used.is_empty():
				data.daily_boss+=1
		if mode=="journey" and win:
			journey_life=r.lives
			journey_depth+=1
			if journey_depth==6:
				reward+=40+journey_bonus
				data.journeys+=1
		data.gems+=reward
		data.xp+=r.hits*12+(50 if win else 0)
		save()
	go("result")
	sound(2.0 if win else 0.65)

func _process(delta):
	var dt=minf(delta,0.04)
	clock+=dt
	flash=maxf(0,flash-dt)
	message_time=maxf(0,message_time-dt)
	if state=="intro" and fall>=0 and impact<0 and clock-fall>=0.52:
		impact=clock
		sound()
		vibrate(18)
	if state=="intro" and impact>=0 and clock-impact>0.65:
		go("menu")
	if state=="game":
		if held:
			held_time+=dt
		if transition>0:
			transition=maxf(0,transition-dt)
			morph=smoothstep(0,1,1-transition/0.85)
			if transition==0:
				shape=next_shape
				morph=0
				r.guard=0.2
		else:
			feedback(r.step(dt,held and held_time>0.18))
		ring_visual=lerpf(ring_visual,0.67 if r.dual() and r.ring==1 else 1.0,minf(1,dt*14))
		for q in waves:
			q.age+=dt
		waves=waves.filter(func(q):return q.age<0.8)
		for q in sparks:
			q.age+=dt
			q.p+=q.v*dt
		sparks=sparks.filter(func(q):return q.age<0.65)
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED and state=="game":
		go("pause")

func text_at(s,y,fs=28,c=Color.WHITE,x=-1.0):
	if state!="intro":
		c=Color("#24223f")
	var font=ThemeDB.fallback_font
	var w=font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var cx=size_screen().x/2 if x<0 else x
	draw_string(font,Vector2(cx-w/2,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func glow(p,c,rad):
	if data.fx:
		for i in range(12,0,-1):
			draw_circle(p,rad*i/12.0,Color(c,0.012),true,-1,true)

func panel(rect,title,action,c=Color.WHITE,sub="",enabled=true):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(1,1,1,0.85 if action=="stage_start" else 0.48 if enabled else 0.22)
	style.set_corner_radius_all(30)
	style.set_border_width_all(2)
	style.border_color=Color(1,1,1,0.7)
	style.shadow_color=Color(0.15,0.12,0.27,0.16)
	style.shadow_size=9
	style.shadow_offset=Vector2(0,6)
	draw_style_box(style,rect)
	var fs=mini(44,int(rect.size.x/maxf(3,str(title).length())*1.65))
	text_at(title,rect.position.y+rect.size.y*(0.55 if sub!="" else 0.66),fs,Color("#24223f"),rect.get_center().x)
	if sub!="":
		text_at(sub,rect.position.y+rect.size.y*0.83,24,Color("#50466c"),rect.get_center().x)
	if enabled:
		buttons.append({"rect":rect,"action":action})

func row_button(i,title,action,sub="",enabled=true,c=Color("#9ce6ff")):
	var s=size_screen()
	panel(Rect2(s.x*0.1,s.y*(0.19+i*0.092),s.x*0.8,s.y*0.074),title,action,c,sub,enabled)

func header(title):
	text_at(title,size_screen().y*0.10,42)
	panel(Rect2(24,24,92,60),"<","back")

func line(a,b,c,w=1.5,s=1.0):
	var pts=PackedVector2Array()
	var n=maxi(6,int(absf(b-a)*360))
	for i in range(n+1):
		pts.append(point(lerpf(a,b,float(i)/n),s))
	draw_polyline(pts,c,w,true)

func ball_color():
	return Color.WHITE if data.orb==0 else Color.from_hsv(fposmod(float(data.orb)*0.137,1),0.46,1)

func draw_ball(t,s,active=true):
	var p=point(t,s)
	var c=ball_color()
	if active:
		glow(p,c,34)
	draw_circle(p,9 if active else 7,Color(c,1 if active else 0.35),true,-1,true)
	draw_circle(p,4,Color(1,1,1,1 if active else 0.3),true,-1,true)
	if active and r.shield:
		draw_arc(p,17,0,TAU,48,Color(c,0.6),1.2,true)

func draw_game():
	var s=size_screen()
	var c=Color("#6b579f")
	var center=Vector2(s.x/2,s.y*0.50)
	glow(center,c,s.x*0.6)
	text_at(str(r.score),s.y*0.15,100)
	text_at("  ".join(["HP "+str(r.lives),"COMBO "+str(r.combo),"BEST "+str(data.best)]),s.y*0.20,32,c)
	text_at(Rules.NAMES[r.rule],s.y*0.24,34,c)
	panel(Rect2(24,24,84,64),"II","pause",c)
	var progress=float(r.hits%10)/10
	if r.max_hp>0:
		progress=float(r.hp)/r.max_hp
	draw_rect(Rect2(s.x*0.15,s.y*0.265,s.x*0.7,4),Color("#243343"))
	draw_rect(Rect2(s.x*0.15,s.y*0.22,s.x*0.7*progress,4),c)
	if r.rule==6 and transition==0:
		line(r.gap+0.04,r.gap+0.96,Color("#ffffff"),5)
	else:
		line(0,1,Color("#8297ab"),2)
	if r.dual():
		line(0,1,Color("#8297ab"),1.6,0.67)
	if transition==0:
		for o in r.obstacles:
			var p=point(o.x,0.67 if o.y==1 else 1.0)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-10),p+Vector2(10,0),p+Vector2(0,10),p+Vector2(-10,0)]),Color("#ff7188"))
		if r.rule==10:
			var p=point(r.portal,0.67 if r.ring==1 else 1.0)
			draw_arc(p,19,0,TAU,48,c,2,true)
		var w=r.hit_width()
		var scale_ring=0.67 if r.target_ring==1 else 1.0
		if r.rule==5:
			line(r.target+0.35-w/2,r.target+0.35+w/2,Color("#d96a7f"),4)
		if r.rule!=7 or r.age<0.9:
			line(r.target-w/2,r.target+w/2,Color(c,0.16),12,scale_ring)
			line(r.target-w/2,r.target+w/2,c,4,scale_ring)
			line(r.target-w*0.16,r.target+w*0.16,Color.WHITE,2,scale_ring)
		if r.rule==8:
			draw_arc(center,75,-PI/2,-PI/2+TAU*clampf(1-r.age/maxf(3,1.35/r.speed),0,1),64,c,2,true)
	if shape!=7:
		text_at("×"+str(mini(10,1+int(r.combo/3))),center.y+10,64,Color(c,0.8))
		text_at("الرنين",center.y+45,15,Color("#738ca1"))
	if r.rule==4:
		draw_ball(fposmod(r.active_t()+0.5,1),1,false)
	draw_ball(r.active_t(),ring_visual)
	for q in waves:
		if q.age>=0:
			draw_arc(q.p,10+q.age*145,0,TAU,64,Color(c,clampf(1-q.age/0.8,0,1)*0.7),1.5,true)
	for q in sparks:
		draw_circle(q.p,2,Color(c,clampf(1-q.age/0.65,0,1)))
	if flash>0:
		draw_rect(Rect2(Vector2(3,3),s-Vector2(6,6)),Color(1,0.2,0.3,flash),false,3)
	text_at(message if message_time>0 else ("اضغط مطولاً للإبطاء" if r.rule==0 else Rules.NAMES[r.rule]),s.y*0.81,36,c)
	if r.event_left>0:
		text_at(r.event_name,s.y*0.865,20,c)
	draw_rect(Rect2(s.x*0.2,s.y*0.89,s.x*0.6,4),Color("#243343"))
	draw_rect(Rect2(s.x*0.2,s.y*0.89,s.x*0.6*r.energy/r.max_energy,4),c)
	if mode!="zen":
		for i in range(data.powers.size()):
			var k=int(data.powers[i])
			panel(Rect2(s.x*(0.1+i*0.42),s.y*0.88,s.x*0.38,s.y*0.09),POWER_NAMES[k],"power:"+str(k),c,"",not k in used)

func _draw():
	var s=size_screen()
	var c=COLORS[world]
	buttons.clear()
	if state=="intro":
		draw_rect(Rect2(Vector2.ZERO,s),Color.BLACK)
	else:
		for j in range(96):
			draw_rect(Rect2(0,s.y*j/96.0,s.x,s.y/96.0+1),Color("#e8e8f4").lerp(Color("#9daecf"),j/95.0))
		for j in range(32,0,-1):
			draw_circle(Vector2(s.x/2,s.y*0.42),s.x*0.78*j/32.0,Color(1,1,1,0.013),true,-1,true)
	if state!="intro":
		for i in range(42):
			draw_circle(Vector2(fposmod(i*137.3,s.x),fposmod(i*211.7,s.y)),1,Color(c,0.08+0.06*sin(clock+i)))
	match state:
		"intro","menu":
			var ground=Vector2(s.x/2,s.y*0.73)
			if impact<0:
				var y=bounce()
				if fall>=0:
					y=lerpf(fall_y,ground.y,pow(clampf((clock-fall)/0.52,0,1),2))
				draw_circle(Vector2(ground.x,y),8,Color.WHITE)
			else:
				var e=clock-impact
				glow(ground,c,s.x*0.85)
				for i in range(8):
					var a=e-i*0.16
					if a>=0 and a<3.2:
						var pts=PackedVector2Array()
						var rad=8+a*s.x*0.36
						for j in range(97):
							var t=j*TAU/96
							pts.append(ground+Vector2(cos(t)*rad,sin(t)*rad*0.28))
						draw_polyline(pts,Color(c,(1-a/3.2)*0.8),1.5,true)
			if state=="menu":
				text_at("نبض الرنين",s.y*0.12,80)
				text_at("PULSE : RESONANCE",s.y*0.165,28,c)
				draw_core(Vector2(s.x/2,s.y*0.38),s.x*0.205)
				draw_stage_strip(s,c)
				panel(Rect2(s.x*0.08,s.y*0.76,s.x*0.84,s.y*0.09),"ابدأ المرحلة "+str(selected_stage),"stage_start",c)
				panel(Rect2(s.x*0.08,s.y*0.86,s.x*0.84,s.y*0.085),"اللعب اللانهائي","endless",c)
				panel(Rect2(s.x*0.25,s.y*0.02,s.x*0.5,s.y*0.055),"التجهيزات","setup",c)
				pass
		"worlds":
			header(trn("WORLDS","العوالم"))
			for i in range(5):
				row_button(i,AR_WORLDS[i] if data.arabic else WORLDS[i],"world:"+str(i),str(data.unlock[i])+" / 20",true,COLORS[i])
		"map":
			header(AR_WORLDS[world] if data.arabic else WORLDS[world])
			for i in range(20):
				var x=i%4
				var y=int(i/4)
				var k=str(world)+":"+str(i+1)
				panel(Rect2(s.x*(0.08+x*0.22),s.y*(0.18+y*0.105),s.x*0.18,s.y*0.08),str(i+1),"level:"+str(i+1),c,"★".repeat(int(data.stars.get(k,0))),i+1<=data.unlock[world])
			row_button(6,"SECRET","secret","3 stars in level 5",int(data.stars.get(str(world)+":5",0))==3)
			row_button(7,"BOSS PRACTICE","boss")
		"game":
			draw_game()
		"pause":
			header(trn("PAUSED","توقف مؤقت"))
			row_button(0,trn("RESUME","متابعة"),"resume")
			row_button(1,trn("RESTART","إعادة"),"retry")
			row_button(2,trn("التجهيزات","التجهيز"),"setup")
			row_button(3,trn("الرئيسية","الرئيسية"),"home")
		"result":
			text_at("اكتملت المرحلة" if won else "انتهت الجولة",s.y*0.22,44,c)
			text_at(str(r.score),s.y*0.33,78)
			text_at("★".repeat(result_stars)+"☆".repeat(3-result_stars),s.y*0.39,42,Color("#f1d38e"))
			text_at("HITS "+str(r.hits)+"   PERFECT "+str(r.perfect),s.y*0.45,25)
			text_at("GEMS +"+str(reward),s.y*0.49,30,c)
			row_button(4,"التالي","next","",won and ((mode=="campaign" and (world*20+level)<100 and not practice) or (mode=="journey" and journey_depth<6)))
			row_button(5,"إعادة المحاولة","retry")
			row_button(6,"الرئيسية","home")
		"setup":
			header("التجهيزات")
			row_button(0,"الصعوبة","difficulty",["سهل","عادي","صعب","خبير","كابوس"][int(data.difficulty)])
			row_button(1,"كرات الطاقة","shop","GEMS "+str(data.gems))
			row_button(2,"التطويرات","lab")
			row_button(3,"المهمات","missions")
			row_button(4,"القدرات","powers")
			row_button(5,"أنماط اللعب","modes")
			row_button(6,"الإحصائيات","stats")
			row_button(7,"الإعدادات","settings")
		"difficulty":
			header("الصعوبة")
			for i in range(5):
				row_button(i,["سهل","عادي","صعب","خبير","كابوس"][i],"diff:"+str(i),"مختار" if data.difficulty==i else "")
		"shop":
			header("ORBS  ◇ "+str(data.gems))
			for j in range(6):
				var i=shop_page*6+j
				if i>=BALLS.size():
					break
				row_button(j,BALLS[i],"orb:"+str(i),"مجهزة" if data.orb==i else "مملوكة" if i in data.owned else str(COSTS[i])+" GEMS",i in data.owned or data.gems>=COSTS[i],Color.from_hsv(fposmod(i*0.137,1),0.45,1))
			row_button(6,"المزيد","shop_next")
		"lab":
			header("التطويرات")
			for i in range(3):
				row_button(i,["TARGET +3%","ENERGY +15","REWARDS +5%"][i],"up:"+str(i),str(data.up[i])+"/5  ◇ "+str(40*(int(data.up[i])+1)),data.up[i]<5 and data.gems>=40*(int(data.up[i])+1))
			row_button(4,"ORB UPGRADE","orb_up",str(data.orb_levels[int(data.orb)])+"/5",data.orb_levels[int(data.orb)]<5 and data.gems>=30*int(data.orb_levels[int(data.orb)]))
		"powers":
			header("القدرات")
			for i in range(4):
				row_button(i,POWER_NAMES[i],"select_power:"+str(i),"مجهزة" if i in data.powers else "اختيار")
		"missions":
			header("المهمات اليومية")
			var vals=[data.daily_hits,data.daily_combo,data.daily_worlds.size(),data.daily_boss]
			var goals=[30,15,3,1]
			for i in range(4):
				row_button(i,["30 HITS","15 COMBO","3 WORLDS","BOSS WITHOUT POWERS"][i],"claim:"+str(i),str(vals[i])+"/"+str(goals[i]),vals[i]>=goals[i] and not i in data.claimed)
		"stats":
			header("الإحصائيات")
			var keys=["hits","perfect","combo","runs","bosses","journeys","best","xp"]
			for i in range(keys.size()):
				text_at(keys[i].to_upper()+"   "+str(data[keys[i]]),s.y*(0.22+i*0.085),30,c)
		"settings":
			header("الإعدادات")
			for i in range(4):
				var k=["sound","fx","vibration","arabic"][i]
				row_button(i,k.to_upper(),"toggle:"+k,"تشغيل" if data[k] else "إيقاف")
		"modes":
			header("أنماط اللعب")
			var modes=["survival","nightmare","daily","weekly","zen","journey","training"]
			for i in range(modes.size()):
				row_button(i,modes[i].to_upper(),"mode:"+modes[i])
		"training":
			header("التدريب")
			for i in range(11):
				panel(Rect2(s.x*(0.07+(i%2)*0.46),s.y*(0.18+int(i/2)*0.115),s.x*0.40,s.y*0.09),Rules.NAMES[i],"train:"+str(i),c)
		"journey":
			header("UNKNOWN JOURNEY")
			text_at(str(journey_depth+1)+"/6  HP "+str(journey_life),s.y*0.16,26,c)
			if journey_depth==5:
				row_button(1,"FINAL BOSS","route:boss")
			else:
				row_button(1,"FIGHT","route:fight")
				row_button(2,"ELITE","route:elite")
				row_button(3,"REST" if journey_life<5 else "TREASURE","route:rest" if journey_life<5 else "route:treasure")

func bounce():
	return size_screen().y*0.73-150-absf(sin(clock*2.4))*180

func action(a):
	var parts=a.split(":")
	var k=parts[0]
	var v=parts[1] if parts.size()>1 else ""
	var i=int(v) if v.is_valid_int() else 0
	match k:
		"home":
			go("menu")
		"back":
			if state=="worlds":
				go("menu")
			elif state=="map":
				go("worlds")
			elif state=="pause":
				go("game")
			elif state=="setup":
				go("menu")
			else:
				go("setup")
		"worlds","setup","difficulty","lab","missions","powers","stats","settings","modes":
			go(k)
		"shop":
			shop_page=0
			go("shop")
		"shop_next":
			shop_page=(shop_page+1)%4
		"stage_page":
			stage_page=clampi(stage_page+i,0,19)
		"stage_pick":
			selected_stage=i
		"stage_start":
			start_game("campaign",int((selected_stage-1)/20),(selected_stage-1)%20+1)
		"world":
			world=i
			go("map")
		"level":
			start_game("campaign",world,i)
		"secret":
			start_game("secret",world,15)
		"boss":
			start_game("campaign",world,20,true)
		"endless":
			start_game("endless")
		"pause":
			go("pause")
		"resume":
			go("game") if r!=null else go("menu")
		"retry":
			start_game(mode,world,level,practice)
		"next":
			if mode=="journey":
				go("journey")
			else:
				var n=world*20+level
				start_game("campaign",int(n/20),n%20+1)
		"diff":
			data.difficulty=i
			save()
		"toggle":
			data[v]=not data[v]
			save()
		"orb":
			if not i in data.owned:
				data.gems-=COSTS[i]
				data.owned.append(i)
			data.orb=i
			save()
		"up":
			data.gems-=40*(int(data.up[i])+1)
			data.up[i]+=1
			save()
		"orb_up":
			data.gems-=30*int(data.orb_levels[int(data.orb)])
			data.orb_levels[int(data.orb)]+=1
			save()
		"select_power":
			if i in data.powers:
				data.powers.erase(i)
			else:
				if data.powers.size()>=2:
					data.powers.pop_front()
				data.powers.append(i)
			save()
		"power":
			if not i in used:
				used.append(i)
				match i:
					0:r.shield=true
					1:r.slow=5
					2:r.wide=5
					3:r.boost=5
		"claim":
			if not i in data.claimed:
				data.claimed.append(i)
				data.gems+=[25,35,40,50][i]
				save()
		"mode":
			if v=="training":
				go("training")
			elif v=="journey":
				journey_depth=0
				journey_life=4
				journey_width=1
				journey_bonus=0
				go("journey")
			else:
				start_game(v)
		"train":
			training=i
			start_game("training",0,1,true)
		"route":
			if v=="rest" or v=="treasure":
				if v=="rest":
					journey_life+=1
				else:
					journey_width*=1.12
					journey_bonus+=5
				journey_depth+=1
			else:
				journey_kind=v
				start_game("journey",rng.randi_range(0,4),20 if v=="boss" else 3+journey_depth)

func _input(event):
	var pressed=false
	var released=false
	var pos=Vector2.ZERO
	if event is InputEventScreenTouch:
		if event.index!=0:
			return
		pressed=event.pressed
		released=not pressed
		pos=event.position
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not OS.has_feature("android"):
		pressed=event.pressed
		released=not pressed
		pos=event.position
	else:
		return
	if released:
		if held and state=="game":
			held=false
			play_tap()
		return
	if not pressed:
		return
	if state=="intro":
		if fall<0:
			fall_y=bounce()
			fall=clock
		return
	for b in buttons.duplicate():
		if b.rect.has_point(pos):
			action(b.action)
			return
	if state=="game":
		var s=size_screen()
		if pos.y>s.y*0.24 and pos.y<s.y*0.81:
			held=true
			held_time=0

func draw_core(p,rad):
	for i in range(64,0,-1):
		var t=float(i)/64
		var col=Color("#24223f").lerp(Color("#ffffff"),pow(1-t,0.7))
		if t>0.88:
			col=Color("#6b579f").lerp(Color("#24223f"),(1-t)/0.12)
		draw_circle(p+Vector2(-rad*0.26,-rad*0.30)*(1-t),rad*t,col,true,-1,true)
	for j in range(3):
		var pts=PackedVector2Array()
		for i in range(121):
			var a=i*TAU/120
			pts.append(p+Vector2(cos(a)*rad*(1.54+j*0.1),sin(a)*rad*(0.45+j*0.06)).rotated(clock*0.12+j*1.05))
		draw_polyline(pts,Color(1,1,1,0.75),3,true)

func draw_stage_strip(s,c):
	text_at("رحلة الرنين   "+str(selected_stage)+" / 100",s.y*0.61,44,c)
	for j in range(5):
		var n=stage_page*5+j+1
		var k=str(int((n-1)/20))+":"+str((n-1)%20+1)
		panel(Rect2(s.x*(0.12+j*0.153),s.y*0.64,s.x*0.14,s.y*0.075),str(n),"stage_pick:"+str(n),Color.WHITE if n==selected_stage else c,"زعيم" if n%10==0 else "★".repeat(int(data.stars.get(k,0))))
	panel(Rect2(s.x*0.015,s.y*0.64,s.x*0.09,s.y*0.075),"<","stage_page:-1",c)
	panel(Rect2(s.x*0.89,s.y*0.64,s.x*0.09,s.y*0.075),">","stage_page:1",c)
