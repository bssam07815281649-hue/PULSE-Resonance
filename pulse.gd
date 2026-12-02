extends Node2D

const Rules = preload("res://resonance_rules.gd")
const Art=preload("res://systems/visuals.gd")
const Catalog=preload("res://systems/catalog.gd")
const Profile=preload("res://systems/profile.gd")
const Music=preload("res://systems/music.gd")
var face=FontVariation.new()
var art=Art.new()
var music=Music.new()
var history=[]
var offset=0.0
var drag_origin=Vector2.ZERO
var drag_offset=0.0
var dragging=false
var rail_velocity=0.0
var press_action=""
var gallery=0
var result_age=0.0
var profile_path=Profile.FILE
var default_data
var safe_rect=Rect2()
var trail=[]
var last_trail=0.0
const BALLS = ["Pulse","Flame","Ice","Ghost","Sun","Void","Pearl","Jade","Ruby","Amber","Nova","Moon","Comet","Quartz","Aurora","Ocean","Solar","Nebula","Eclipse","Prism"]
const COSTS = [0,35,45,75,90,150,180,200,220,240,260,280,300,330,360,400,450,500,550,650]
var data = {"schema":2,"theme":0,"music":2,"volume":3,"quality":2,"intro_seen":false,"records":{},"week_hits":0,"week_claim":false,"gems":0,"xp":0,"best":0,"unlock":[1,1,1,1,1],"stars":{},"secrets":[],"owned":[0],"orb":0,"orb_levels": [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],"up":[0,0,0],"difficulty":1,"powers":[0,1],"sound":true,"fx":true,"vibration":true,"arabic":true,"hits":0,"misses":0,"perfect":0,"bosses":0,"runs":0,"combo":0,"journeys":0,"day":"","week":"","daily_hits":0,"daily_combo":0,"daily_worlds":[],"daily_boss":0,"claimed":[],"daily_win":false,"weekly_win":false}
var selected_stage=1
var state="intro"
var clock=0.0
var fall=-1.0
var fall_y=0.0
var impact=-1.0
var reveal_origin=Vector2.ZERO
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
var cues={}
var audio_players=[]
var audio_index=0
var rng=RandomNumberGenerator.new()

func _ready():
	rng.randomize()
	face.base_font=preload("res://art/NotoSansArabic-Bold.ttf")
	face.fallbacks=[preload("res://art/NotoSans-Bold.ttf"),ThemeDB.fallback_font]
	default_data=data.duplicate(true)
	art.install(self)
	add_child(music)
	get_tree().auto_accept_quit=false
	update_safe_area()
	get_viewport().size_changed.connect(update_safe_area)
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
	cues=preload("res://systems/cues.gd").create()
	for i in range(8):
		var p=AudioStreamPlayer.new()
		add_child(p)
		audio_players.append(p)

func trn(en,ar):
	return ar if data.arabic else en

func load_save():
	data=Profile.read(data,profile_path)
	reset_daily()

func save():
	if not Profile.write(data,profile_path):push_warning("Could not write player profile")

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
		data.week_hits=0
		data.week_claim=false

var unlocked_stage=0
var unlock_time=-10.0
var countdown=0.0
var countdown_last=0
var perfect_chain=0
var full_resonance=false
var new_record=false
var victory_note=0
var preview_bolts=[]
var preview_impact=0.0

func preview_stage():
	return mode=="campaign" and world==0 and level<=5

func performance_label():
	var ratio=float(r.perfect)/maxf(1,r.hits+r.misses)
	if not won:return trn("Keep trying!","كنت قريباً!" if r.hits>0 else "حاول مجدداً")
	if ratio>=1:return trn("Perfect!","مثالي!")
	if ratio>=.9:return trn("Legendary!","أداء أسطوري!")
	if ratio>=.8:return trn("Amazing!","مذهل!")
	if ratio>=.7:return trn("Excellent!","ممتاز!")
	if ratio>=.5:return trn("Well done!","أحسنت!")
	return trn("Good start!","بداية موفقة!")

func sound(pitch=1.0,cue="hit"):
	if data.sound and not audio_players.is_empty():
		var p=audio_players[audio_index%audio_players.size()]
		audio_index+=1
		p.volume_db=linear_to_db(data.volume*0.16)
		p.stream=cues[cue]
		p.pitch_scale=pitch
		p.play()

func vibrate(ms):
	if data.vibration and OS.has_feature("android"):
		Input.vibrate_handheld(ms)

func go(s):
	state=s
	Engine.max_fps=60 if s in ["intro","menu","game","shop","result"] else 30
	dragging=false
	press_action=""
	result_age=0.0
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
	return safe_rect.size

func update_safe_area():
	safe_rect=get_viewport_rect()
	if OS.has_feature("android"):
		var transform=get_viewport().get_screen_transform().affine_inverse()
		var area=transform*Rect2(DisplayServer.get_display_safe_area())
		var clipped=safe_rect.intersection(area)
		if clipped.has_area():safe_rect=clipped
	position=safe_rect.position
	queue_redraw()


func point(t,s=1.0):
	var z=size_screen()
	var radius=minf(z.x*0.417,z.y*0.32)
	return Vector2(z.x/2,z.y*0.485)+sample(t,shape).lerp(sample(t,next_shape),morph)*radius*s

func start_game(m,w=0,l=1,p=false):
	if m=="campaign" and not p and not stage_unlocked(w*20+l):return
	reset_daily()
	mode=m
	world=w
	level=l
	practice=p
	history.clear()
	trail.clear()
	if m=="campaign" and not p:selected_stage=w*20+l
	r=Rules.new()
	var d=Rules.stage_difficulty(w*20+l) if m=="campaign" else int(data.difficulty)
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
	if orb>=6:
		match orb%4:
			0:r.max_energy+=8+orb; r.energy=r.max_energy
			1:r.point_multiplier+=0.04+orb*0.004
			2:r.width*=1.02+orb*0.002
			3:r.speed*=0.99-orb*0.002
	shape=(w*20+l-1)%8 if m=="campaign" else 0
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
	preview_bolts.clear()
	preview_impact=0.0
	countdown=0.8 if preview_stage() else 3.0
	countdown_last=0
	perfect_chain=0
	full_resonance=false
	new_record=false
	go("game")
	if r.max_hp>0:sound(.8+maxi(0,r.boss_id)*.045,"boss")

func rule_for(h):
	if mode=="training":
		return training
	var n=world*20+level-1
	if mode=="campaign":
		if r.max_hp>0:
			return Catalog.BOSSES[int(n/10)][2+r.phase]
		if n<5:return 0 if n<3 else 1
		if n<3:return 0 if n<2 else 1
		var group=Catalog.CHAPTERS[int(n/10)]
		return group[n%group.size()]
	if mode=="secret":return Catalog.SECRET_RULES[world][int(h/4)%2]
	if mode in ["daily","weekly"]:return Rules.ALL[(absi(hash(data.day if mode=="daily" else data.week))%11+int(h/4))%11]
	return Rules.ALL[int(h/4)%11]

func effect(pos):
	if not data.fx:
		return
	for i in range(3 if message=="PERFECT" else 2):
		waves.append({"p":pos,"age":-i*0.09})
	for i in range([4,10,18][int(data.quality)]):
		sparks.append({"p":pos,"v":Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(30,180),"age":0.0})

func feedback(s,hit_t=0.0):
	if s=="":
		return
	message=s
	message_time=0.85
	if s=="PERFECT":
		perfect_chain+=1
		if perfect_chain>=10:
			if not full_resonance:sound(2.8,"bell")
			full_resonance=true
			r.score+=25
	elif s in ["GOOD","MISS"]:
		perfect_chain=0
		full_resonance=false
	if s=="MISS":
		flash=0.3
		sound(1,"miss")
		vibrate(45)
		if r.lives<=0:
			finish(false)
	else:
		sound(1.4+float(r.combo%12)*0.08)
		effect(point(hit_t,ring_visual))
		if s=="PERFECT":
			sound(2.5)
			vibrate(12)

func play_tap():
	if transition>0 or countdown>0:
		return
	var old_phase=r.phase
	var hit_t=r.active_t()
	var gold=r.preview_gold
	var result=r.tap()
	if preview_stage() and result in ["GOOD","PERFECT"]:
		preview_bolts.append({"p":point(hit_t,ring_visual),"age":0.0,"gold":gold,"perfect":result=="PERFECT"})
		if gold:sound(2.1,"bell")
	feedback(result,hit_t)
	if state!="game" or not result in ["GOOD","PERFECT"]:
		return
	if (r.max_hp>0 and r.hp==0) or (r.max_hp==0 and r.hits>=r.goal):
		finish(true)
		return
	if preview_stage() and level>=3 and r.hits in [3,6,9]:
		next_shape=(shape+1)%8
		transition=.85
	elif r.hits%10==0 and mode!="training":
		next_shape=(shape+1)%8
		transition=0.85
		r.score+=50
	if r.max_hp>0 and old_phase!=r.phase:
		r.set_rule(rule_for(r.hits))
		sound(.75+r.phase*.16+maxi(0,r.boss_id)*.045,"boss")
	elif r.hits%4==0 and mode not in ["training","campaign"] and r.max_hp==0:
		r.set_rule(rule_for(r.hits))
	if r.hits%7==0 and not mode in ["training","zen","daily","weekly"]:
		r.event_name=["Fever","Freeze","Treasure","Rush"][r.rng.randi_range(0,3)]
		r.event_left=6

func finish(win):
	won=win
	victory_note=0
	new_record=not practice and mode not in ["zen","training"] and r.score>int(data.records.get(mode,0))
	result_stars=0 if not win else 3 if r.misses==0 else 2 if float(r.hits)/maxf(1,r.hits+r.misses)>=0.8 else 1
	reward=int((r.hits/2.0+(8 if win else 0)+r.bonus)*(1+float(data.up[2])*0.05)*(1.25 if data.orb==5 else 1.0))
	if win and r.misses==0:reward+=10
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
			reward+=40+world*15
		if win and mode=="campaign":
			var next_stage=world*20+level+1
			if next_stage<=100 and not stage_unlocked(next_stage):
				unlocked_stage=next_stage
				unlock_time=clock
			data.unlock[world]=mini(20,maxi(int(data.unlock[world]),level+1))
			var key=str(world)+":"+str(level)
			data.stars[key]=maxi(int(data.stars.get(key,0)),result_stars)
			if not data.has("stage_accuracy"):data.stage_accuracy={}
			data.stage_accuracy[key]=maxf(float(data.stage_accuracy.get(key,0)),float(r.perfect)/maxf(1,r.hits+r.misses))
			if level%10==0:reward+=10
		if win and r.max_hp>0:reward+=10+int((world*20+level)/10)*2
		data.records[mode]=maxi(int(data.records.get(mode,0)),r.score)
		data.week_hits+=r.hits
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
	art.theme(int(data.theme))
	if state!="intro":music.tick(dt,state=="game",r.combo if state=="game" else 0,state=="game" and r.max_hp>0,data.music)
	if state=="result":
		result_age+=dt
		if won and victory_note<result_stars and result_age>=.3+victory_note*.32:
			sound(1.4+victory_note*.35,"bell")
			victory_note+=1
	if state=="game" and countdown>0:
		countdown=maxf(0,countdown-dt)
		var tick=int(ceil(countdown))
		if tick!=countdown_last:
			countdown_last=tick
			sound(1.6 if tick==0 else 1.0,"tap")
		queue_redraw()
		return
	if state=="menu" and not dragging:
		offset=clampf(offset+rail_velocity*dt,0,95)
		rail_velocity=move_toward(rail_velocity,0,dt*50)
	if state=="game":
		preview_impact=maxf(0,preview_impact-dt*2.5)
		for bolt in preview_bolts:
			bolt.age+=dt
			if bolt.age>=.18 and bolt.age-dt<.18:preview_impact=1.0
		preview_bolts=preview_bolts.filter(func(b):return b.age<.45)
		last_trail+=dt
		if last_trail>0.025:
			last_trail=0
			trail.push_front(point(r.active_t(),ring_visual))
			if trail.size()>3+int(data.orb)%5:trail.pop_back()
	flash=maxf(0,flash-dt)
	message_time=maxf(0,message_time-dt)
	if state=="intro" and fall>=0 and impact<0:
		impact=clock
		sound(1,"bell")
		vibrate(18)
	if state=="intro" and impact>=0 and clock-impact>1.65:
		data.intro_seen=true
		save()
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
	if state in ["intro","menu","game","shop","result"] or press_action!="":queue_redraw()

func _exit_tree():
	for player in audio_players:player.stop()
	for player in music.voices:player.stop()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED:
		if state=="game":go("pause")
		if default_data!=null:save()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		back()

func back():
	if state=="menu":
		save()
		get_tree().quit()
	elif state=="intro":go("menu")
	elif state=="game":go("pause")
	elif state=="pause":go("game")
	elif state=="result":go("menu")
	elif not history.is_empty():go(history.pop_back())
	else:go("menu")

func open_page(page):
	history.append(state)
	go(page)

func label(pair):
	return pair[0 if data.arabic else 1]

func text_at(value,y,fs=28,color=null,x=-1.0,max_width=-1.0):
	var text=str(value)
	var center=size_screen().x/2 if x<0 else x
	var width=size_screen().x*0.91 if max_width<0 else max_width
	var font_size=int(fs)
	var measured=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	if measured>width:font_size=maxi(14,int(font_size*width/measured))
	draw_string(face,Vector2(center-width/2,y),text,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,art.palette[3] if color==null else color,TextServer.JUSTIFICATION_NONE,TextServer.DIRECTION_AUTO)

func glow(p,c,rad):
	if not data.fx:return
	for i in range(7,0,-1):draw_circle(p,rad*i/7.0,Color(c,0.013),true,-1,true)

func panel(rect,title,action,c=null,sub="",enabled=true):
	var primary=enabled and (action in ["stage_start","next","resume","buy"] or action=="stage_pick:"+str(selected_stage))
	var pressed=press_action==action and action!=""
	if pressed:rect=rect.grow(-2)
	draw_style_box(art.glass(primary,enabled,pressed),rect)
	if action in ["stage_start","endless"]:
		var icon_center=rect.position+Vector2(rect.size.x*.14,rect.size.y*.50)
		var accent=Color.WHITE if primary else art.palette[2]
		if primary:
			draw_colored_polygon(PackedVector2Array([icon_center+Vector2(-6,-11),icon_center+Vector2(11,0),icon_center+Vector2(-6,11)]),accent)
		else:
			var loop=PackedVector2Array()
			for i in range(41):
				var a=TAU*i/40.
				loop.append(icon_center+Vector2(sin(a)*15,sin(a*2)*6))
			draw_polyline(loop,accent,2.8,true)
	var text_color=Color.WHITE if primary else Color(art.palette[3],1.0 if enabled else 0.56)
	var fs=34 if rect.size.y>75 else 28
	if action.begins_with("stage_pick:"):fs=38 if primary else 31
	var mid=rect.get_center()
	text_at(title,mid.y+(0 if sub!="" else fs*0.34),fs,text_color,mid.x,rect.size.x*0.88)
	if sub!="":text_at(sub,mid.y+rect.size.y*0.33,20,text_color,mid.x,rect.size.x*0.92)
	if enabled:buttons.append({"rect":rect,"action":action})

func row_button(i,title,action,sub="",enabled=true,c=null):
	var s=size_screen()
	panel(Rect2(s.x*0.075,s.y*(0.155+i*0.099),s.x*0.85,s.y*0.082),title,action,c,sub,enabled)

func header(title):
	var s=size_screen()
	text_at(title,s.y*0.10,46,null,s.x*0.54,s.x*0.7)
	panel(Rect2(s.x*.04,s.y*.035,70,62),"‹","back")

func line(a,b,c,w=1.5,s=1.0):
	var pts=PackedVector2Array()
	var n=maxi(6,int(absf(b-a)*360))
	for i in range(n+1):
		pts.append(point(lerpf(a,b,float(i)/n),s))
	draw_polyline(pts,c,w,true)

func draw_ball(t,lane,active=true):
	var p=point(t,lane)
	if active:
		for i in range(trail.size()-1,-1,-1):
			draw_circle(trail[i],maxf(2,(14 if full_resonance else 10)-i*1.25),Color(art.orb_color(int(data.orb)),(.65 if full_resonance else .36)/(1+i*.3)),true,-1,true)
		glow(p,art.orb_color(int(data.orb)),30)
		art.sphere(p,20,int(data.orb),clock)
		if r.shield:draw_arc(p,24,0,TAU,40,Color.WHITE,2,true)
	else:draw_circle(p,9,Color(art.palette[2],.45),true,-1,true)

func meter(rect,ratio):
	draw_rect(rect,Color(art.palette[3],.18))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(ratio,0,1),rect.size.y)),art.palette[2])

func draw_game():
	preload("res://systems/hud.gd").render(self)

func secret_available(i):
	return i in data.secrets or int(data.stars.get(str(i)+":5",0))>=3

func mode_title():
	for entry in Catalog.MODES:
		if entry[0]==mode:return entry[1 if data.arabic else 2]
	return trn("Secret stage","مرحلة سرية") if mode=="secret" else trn("Endless","اللعب اللانهائي")

func _draw():
	preload("res://systems/screens.gd").render(self)

func difficulty_name(i):
	return label([["سهل","Easy"],["متوسط","Medium"],["صعب","Hard"],["خبير","Expert"],["كابوس","Nightmare"]][i])

func orb_perk(i):
	var kind=[0,1,2,3,4,5][i] if i<6 else [6,1,4,2][i%4]
	return label([["طاقة رنين متوازنة","Balanced resonance"],["نقاط إضافية لكل إصابة","Bonus points per hit"],["حركة أبطأ لدقة أعلى","Slower movement"],["درع عند بداية الجولة","Start with a shield"],["قوس إصابة أوسع","Wider target arc"],["بلورات إضافية لكل جولة","Extra crystal rewards"],["احتياطي طاقة أكبر","Larger energy reserve"]][kind])

func bounce():
	return size_screen().y*0.73-150-absf(sin(clock*2.4))*180

func action(a):
	var parts=a.split(":")
	var k=parts[0]
	var v=parts[1] if parts.size()>1 else ""
	var i=int(v) if v.is_valid_int() else 0
	sound(0.8 if k=="back" else 1.08,"power" if k=="power" else "tap")
	queue_redraw()
	match k:
		"home","skip":
			if state=="result" and won and mode=="campaign" and unlocked_stage==world*20+level+1:
				selected_stage=unlocked_stage
				offset=clampf(float(selected_stage-3),0,95)
				unlock_time=clock
			history.clear()
			go("menu")
		"back":back()
		"setup","difficulty","lab","missions","powers","stats","settings","modes","special","achievements","leaderboard","confirm_reset","stage_stats","milestones":
			open_page(k)
		"shop":
			gallery=int(data.orb)
			open_page(k)
		"gallery":gallery=posmod(gallery+i,BALLS.size())
		"buy":action("orb:"+str(gallery))
		"stage_pick":
			if stage_unlocked(i):selected_stage=i
		"accuracy_page":
			accuracy_page=clampi(accuracy_page+i,0,9)
		"stage_start":start_game("campaign",int((selected_stage-1)/20),(selected_stage-1)%20+1)
		"trainboss":
			var n=(i+1)*10-1
			start_game("campaign",int(n/20),n%20+1,true)
		"hidden":
			if secret_available(i):start_game("secret",i,15)
		"theme":
			data.theme=(int(data.theme)+1)%4
			save()
		"quality":
			data.quality=(int(data.quality)+1)%3
			data.fx=data.quality>0
			save()
		"cycle":
			data[v]=(int(data[v])+1)%5
			if v=="volume":data.sound=data.volume>0
			save()
		"erase":
			data=default_data.duplicate(true)
			reset_daily()
			save()
			save()
			selected_stage=1
			offset=0
			history.clear()
			go("menu")
		"endless":
			open_page("endless_difficulty")
		"endless_diff":
			data.difficulty=i
			save()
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
				if n>=100 or not stage_unlocked(n+1):
					go("menu")
					return
				start_game("campaign",int(n/20),n%20+1)
		"diff":
			data.difficulty=i
			save()
		"toggle":
			data[v]=not data[v]
			save()
		"orb":
			if not i in data.owned:
				if data.gems<COSTS[i]:return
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
			if countdown<=0 and not i in used:
				used.append(i)
				match i:
					0:r.shield=true
					1:r.slow=5
					2:r.wide=5
					3:r.boost=5
		"claim":
			if i==4:
				if data.week_hits>=200 and not data.week_claim:
					data.week_claim=true
					data.gems+=80
					save()
			elif not i in data.claimed:
				data.claimed.append(i)
				data.gems+=[25,35,40,50][i]
				save()
		"mode":
			if v=="training":
				open_page("training")
			elif v=="endless":
				open_page("endless_difficulty")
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
	var pos=Vector2.ZERO
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event.index!=0:return
		pos=event.position-position
	elif event is InputEventMouse:
		if event.device==InputEvent.DEVICE_ID_EMULATION:return
		pos=event.position-position
	else:return
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if dragging:
			var pitch=size_screen().x*.185
			var prev=offset
			offset=clampf(drag_offset+(drag_origin.x-pos.x)/pitch,0,95)
			rail_velocity=clampf((offset-prev)*38,-24,24)
			if absf(pos.x-drag_origin.x)>10:press_action=""
		return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
	if event.pressed:
		press_action=""
		for b in buttons:
			if b.rect.has_point(pos):
				press_action=b.action
				break
		if state=="menu" and pos.y/size_screen().y>.60 and pos.y/size_screen().y<.75:
			dragging=true
			drag_origin=pos
			drag_offset=offset
			rail_velocity=0
		elif press_action=="" and state=="intro" and fall<0:
			reveal_origin=pos
			fall=clock
		elif press_action=="" and state=="game" and countdown<=0 and pos.y>size_screen().y*.22 and pos.y<size_screen().y*.80:
			held=true
			held_time=0
		queue_redraw()
	else:
		var selected=press_action
		press_action=""
		dragging=false
		if event is InputEventScreenTouch and event.canceled:
			held=false
			return
		if held and state=="game":
			held=false
			play_tap()
		elif selected!="":
			for b in buttons:
				if b.action==selected and b.rect.has_point(pos):
					action(selected)
					break
		queue_redraw()

func ellipse(p,radii,tilt,col,begin=0.,end=TAU):
	var pts=PackedVector2Array()
	for i in range(81):
		var a=lerpf(begin,end,i/80.)
		pts.append(p+Vector2(cos(a)*radii.x,sin(a)*radii.y).rotated(tilt))
	draw_polyline(pts,col,2,true)

func draw_core(p,rad,orb=-1):
	if orb<0:orb=int(data.orb)
	var c=art.orb_color(orb)
	var tilt=-.31+.055*sin(clock*.36)
	glow(p,c,rad*1.32)
	ellipse(p,Vector2(rad*1.66,rad*.47),tilt,Color(c,.68))
	ellipse(p,Vector2(rad*1.38,rad*.64),tilt+.98,Color(1,1,1,.88))
	art.sphere(p,rad,orb,clock)
	var a=clock*.56
	var satellite=p+Vector2(cos(a)*rad*1.66,sin(a)*rad*.47).rotated(tilt)
	if state=="menu":
		art.orbit_player(satellite,20,orb,clock)
		art.satellite.z_index=4 if sin(a)>=0 else -1
	# The near half crosses the glass, the far half is occluded by the sprite.
	art.near_ring.position=p
	art.near_ring.radius=rad
	art.near_ring.tilt=tilt
	art.near_ring.visible=true
	art.near_ring.queue_redraw()

func draw_stage_strip(s,c):
	text_at(trn("Resonance journey","رحلة الرنين"),s.y*.585,36,c)
	var pitch=s.x*.185
	var start=int(floor(offset))
	for j in range(start,mini(100,start+7)):
		var n=j+1
		var x=s.x*.13+(j-offset)*pitch
		var selected=n==selected_stage
		var h=s.y*(.081 if selected else .068)
		var key=str(int(j/20))+":"+str(j%20+1)
		var stars=int(data.stars.get(key,0))
		text_at(difficulty_name(Rules.stage_difficulty(n)),s.y*.676-h/2-15,24,c,x,pitch*.84)
		var unlocked=stage_unlocked(n)
		var sub=(("♛ " if n%10==0 else "")+"★".repeat(clampi(stars,0,3))) if unlocked else trn("Locked","مقفلة")
		var rect=Rect2(x-pitch*.43,s.y*.676-h/2,pitch*.86,h)
		if n==unlocked_stage and clock-unlock_time<1.8:
			var pulse=sin(clampf((clock-unlock_time)/1.8,0,1)*PI)
			glow(rect.get_center(),c,rect.size.x*(.7+pulse*.5))
		panel(rect,str(n),"stage_pick:"+str(n),c,sub,unlocked)

func stage_difficulty(n):
	return Rules.stage_difficulty(n)

func stage_unlocked(n):
	if n<1 or n>100:return false
	if n==1:return true
	var prev=n-2
	var own=n-1
	return int(data.stars.get(str(int(prev/20))+":"+str(prev%20+1),0))>0 or int(data.stars.get(str(int(own/20))+":"+str(own%20+1),0))>0

var accuracy_page=0
func stage_accuracy(n):
	var key=str(int((n-1)/20))+":"+str((n-1)%20+1)
	return float(data.get("stage_accuracy",{}).get(key,-1))

func milestone_earned(n):
	for j in range(1,n+1):
		if int(data.stars.get(str(int((j-1)/20))+":"+str((j-1)%20+1),0))==0:return false
	return true
