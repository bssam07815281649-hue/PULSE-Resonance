extends RefCounted

static func render(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	var center=Vector2(s.x/2,s.y*.485)
	game.panel(Rect2(s.x*.05,s.y*.03,74,64),"Ⅱ","pause")
	var stage_title=game.trn("Stage ","المرحلة ")+str(game.selected_stage) if game.mode=="campaign" else game.mode_title()
	if game.preview_stage() and game.level==5:stage_title=game.trn("Guardian","حارس الرنين")
	if game.r.max_hp>0 and game.mode=="campaign":stage_title=game.label(game.Catalog.BOSSES[int((game.selected_stage-1)/10)])
	game.text_at(stage_title,s.y*.061,30)
	game.text_at(game.difficulty_name(game.r.difficulty),s.y*.095,23,c)
	game.text_at("♥ "+str(game.r.lives),s.y*.066,32,c,s.x*.86,s.x*.2)
	game.text_at(str(game.r.score),s.y*.155,76+int(8*maxf(0,game.message_time-.50)))
	game.text_at(game.trn("Score","النقاط"),s.y*.19,26,c)
	var progress=float(game.r.hp)/game.r.max_hp if game.r.max_hp>0 else float(game.r.hits)/game.r.goal if game.r.goal<10000 else float(game.r.hits%10)/10.0
	game.meter(Rect2(s.x*.29,s.y*.21,s.x*.42,5),progress)
	if game.r.secondary>=0:game.text_at(game.label(game.Catalog.RULES[game.r.rule])+"  ·  "+game.label(game.Catalog.RULES[game.r.secondary]),s.y*.251,23,c)
	if game.r.max_hp>0:
		var sigil=PackedVector2Array()
		var boss_index=maxi(0,game.r.boss_id)
		var sides=3+boss_index%5
		for j in range(sides*2+1):
			var theta=j*PI/sides+game.clock*(.08+game.r.phase*.04)*(1 if boss_index%2==0 else -1)
			var radius=114. if j%2==0 else 68.+3*boss_index
			sigil.append(center+Vector2.from_angle(theta)*radius)
		game.draw_colored_polygon(sigil,Color(c,.07))
		game.draw_polyline(sigil,Color(c,.31),2.4,true)
		var blades=3+int((game.world*20+game.level)/10)
		for i in range(blades):
			var a=TAU*i/blades+game.clock*(.15+game.r.phase*.12)
			game.draw_arc(center,96+game.r.phase*4,a,a+2.4/blades,10,Color(c,.3),3,true)
	if game.r.rule==6 and game.transition==0:
		game.line(game.r.gap+0.04,game.r.gap+0.96,Color("#ffffff"),5)
		draw_gap_tip(game,game.r.gap+0.04, -1.0,c)
		draw_gap_tip(game,game.r.gap+0.96, 1.0,c)
	else:
		game.line(0,1,Color(c,.32),10)
		game.line(0,1,Color.WHITE,5)
	if game.full_resonance:
		game.line(0,1,Color(c,.22+.12*sin(game.clock*5)),16)
	if game.r.dual():
		game.line(0,1,Color(c,.4),7,0.67)
		game.line(0,1,Color.WHITE,3,0.67)
	if game.transition==0:
		for o in game.r.obstacles:
			var p=game.point(o.x,0.67 if o.y==1 else 1.0)
			draw_sun(game,p)
		if game.r.rule==10:
			var p=game.point(game.r.portal,0.67 if game.r.ring==1 else 1.0)
			game.draw_arc(p,19,0,TAU,48,c,2,true)
		var w=game.r.hit_width()
		var target_color=Color("#e6a52d") if game.r.preview_gold else c
		var scale_ring=0.67 if game.r.target_ring==1 else 1.0
		if game.r.rule==5:
			game.line(game.r.target+0.35-w/2,game.r.target+0.35+w/2,Color("#d96a7f"),4)
		if not game.r.uses(7) or game.r.age<0.9:
			game.line(game.r.target-w/2,game.r.target+w/2,Color(target_color,0.24),19,scale_ring)
			game.line(game.r.target-w/2,game.r.target+w/2,target_color,13,scale_ring)
			game.line(game.r.target-w*0.16,game.r.target+w*0.16,Color.WHITE,2,scale_ring)
		if game.r.rule==8:
			game.draw_arc(center,84,-PI/2,-PI/2+TAU*clampf(1-game.r.age/maxf(3,1.35/game.r.speed),0,1),64,c,2,true)
	if game.preview_stage():
		draw_preview_core(game,center,c)
		var remaining=clampf(1-game.r.age/maxf(.01,game.r.attack_limit),0,1)
		var danger=Color("#ef536c") if remaining<.35 else Color("#45d6c6")
		game.draw_arc(center,150,-PI/2,-PI/2+TAU*remaining,72,danger,5,true)
		if game.r.warning_live:
			game.line(game.r.warning_arc-.018,game.r.warning_arc+.018,Color("#ef536c"),9)
			game.draw_circle(game.point(game.r.warning_arc),8,Color("#ffb2b9"),true,-1,true)
	elif game.shape!=7:
		game.text_at("×"+str(mini(10,1+int(game.r.combo/3))),center.y+10,64,Color(c,0.8))
		game.text_at(game.trn("Resonance","الرنين"),center.y+52,27,c)
	if game.r.rule==4:
		game.draw_ball(fposmod(game.r.active_t()+0.5,1),1,false)
	game.draw_ball(game.r.active_t(),game.ring_visual)
	for q in game.waves:
		if q.age>=0:
			game.draw_arc(q.p,10+q.age*145,0,TAU,64,Color(c,clampf(1-q.age/0.8,0,1)*0.7),1.5,true)
	for q in game.sparks:
		var pigment=game.art.orb_color(int(game.data.orb)).lerp(c,.25)
		var opacity=clampf(1-q.age/.65,0,1)
		match int(game.data.orb)%3:
			0:game.draw_circle(q.p,2.6,Color(pigment,opacity))
			1:game.draw_line(q.p,q.p-q.v*.027,Color(pigment,opacity),2.3,true)
			2:game.draw_arc(q.p,3.8,0,TAU,4,Color(pigment,opacity),1.5,true)
	if game.flash>0:
		game.draw_rect(Rect2(Vector2(3,3),s-Vector2(6,6)),Color(1,0.2,0.3,game.flash),false,3)
	var hint=game.Catalog.RULES[game.r.rule][2 if game.data.arabic else 3]
	if game.message_time>0 and game.message in game.Catalog.FEEDBACK:
		hint=game.label(game.Catalog.FEEDBACK[game.message])
		if game.message=="MISS":
			match game.r.fail_reason:
				"gap":hint=game.trn("Jump before the break","اقفز قبل الفجوة")
				"obstacle":hint=game.trn("Change lanes before the barrier","بدّل المدار قبل العائق")
				"time":hint=game.trn("Time expired","انتهى الوقت")
	if game.preview_stage() and game.r.preview_gold and game.message_time<=0:hint=game.trn("Golden target · bonus crystals","هدف ذهبي · بلورات إضافية")
	if game.full_resonance:hint=game.trn("Full resonance","الرنين الكامل")
	if game.preview_stage() and game.message_time<=0 and not game.r.preview_gold:
		hint=game.trn("Strike before the timer expires!","اضرب قبل انتهاء الوقت!")
	game.text_at(hint,s.y*.775,33)
	if game.countdown>0:
		game.draw_circle(center,80,Color(game.art.palette[0],.94),true,-1,true)
		game.text_at(str(int(ceil(game.countdown))),center.y+25,80,c)
	var energy_title=game.trn("Energy","الطاقة")
	if game.r.event_left>0:energy_title+="  ·  "+game.label(game.Catalog.FEEDBACK[game.r.event_name])
	game.text_at(energy_title,s.y*.831,24,c)
	game.meter(Rect2(s.x*.16,s.y*.852,s.x*.68,7),game.r.energy/game.r.max_energy)
	if game.mode!="zen":
		for i in range(game.data.powers.size()):
			var k=int(game.data.powers[i])
			game.panel(Rect2(s.x*(.075+i*.44),s.y*.887,s.x*.41,s.y*.08),game.Catalog.POWER_ICONS[k]+"  "+game.label(game.Catalog.POWERS[k]),"power:"+str(k),c,"",not k in game.used)

static func draw_sun(game,p):
	var t=game.clock
	for i in range(8,0,-1):
		game.draw_circle(p,24.0+i*1.7,Color(1.0,.42,.08,.018),true,-1,true)
	for j in range(12):
		var a=j*TAU/12.0+t*.19
		var length=5.0+3.0*sin(t*5.0+j*2.3)
		var v=Vector2.from_angle(a)
		var side=v.orthogonal()
		var flame=PackedVector2Array([p+v*20-side*4,p+v*(25+length)+side*sin(t*4+j)*3,p+v*22+side*3])
		game.draw_colored_polygon(flame,Color(1,.43,.07,.8))
		game.draw_line(p+v*21,p+v*(24+length*.6),Color("#ffd36a"),1.8,true)
	for i in range(24,0,-1):
		var f=float(i)/24.0
		var col=Color("#d64b13").lerp(Color("#ffdb78"),pow(1.0-f,.65))
		game.draw_circle(p+Vector2(-5,-6)*(1.0-f),float(i),col,true,-1,true)
	for j in range(7):
		var a=j*2.399+t*.22
		var q=p+Vector2.from_angle(a)*(7.0+float(j%3)*4.0)
		game.draw_arc(q,4.0+j%3,a,a+1.7,9,Color(1,.83,.38,.58),1.4,true)
	game.draw_arc(p,22.5,3.6,5.5,24,Color("#ffe8a3"),1.8,true)

static func draw_gap_tip(game,t,sign_value,c):
	var p=game.point(t,1.0)
	var direction=(game.point(t+sign_value*.003,1.0)-p).normalized()
	var side=direction.orthogonal()
	var tip=PackedVector2Array([p+direction*11,p-direction*9+side*9,p-direction*5,p-direction*9-side*9])
	game.draw_colored_polygon(tip,c)
	var outline=tip.duplicate()
	outline.append(tip[0])
	game.draw_polyline(outline,Color.WHITE,1.8,true)

static func draw_preview_core(game,center,c):
	var progress=clampf(float(game.r.hits)/game.r.goal,0,1)
	var accent=Color("#e6a52d") if game.level==5 else c
	if game.level==5 and progress>.65:accent=Color("#ef536c")
	elif game.level==5 and progress>.3:accent=Color("#b68aff")
	var pulse=game.preview_impact
	var radius=83.0+game.level*4.0+pulse*12.0
	game.glow(center,accent,radius*1.8)
	for j in range(3):
		var orbit=radius+28+j*11
		var angle=game.clock*(.35+j*.18)*(1 if j%2==0 else -1)
		game.draw_arc(center,orbit,angle,angle+2.2,48,Color(accent,.35),2,true)
	for j in range(24):
		var a=TAU*j/24.0+game.clock*.09
		var v=Vector2.from_angle(a)
		game.draw_line(center+v*(radius+24),center+v*(radius+29+(5 if j%4==0 else 0)),Color(accent,.35),2,true)
	for i in range(6,0,-1):
		game.draw_circle(center,radius*i/6.0,Color(accent,.10+pulse*.05),true,-1,true)
	var count=game.r.goal
	for i in range(count):
		var angle=TAU*i/count+game.clock*.18
		if i>=game.r.hits:
			game.draw_arc(center,radius+18,angle,angle+TAU/count*.76,16,accent,5,true)
		else:
			game.draw_arc(center,radius+18,angle,angle+TAU/count*.76,16,Color(accent,.10),2,true)
	game.draw_arc(center,radius,0,TAU,64,Color(1,1,1,.65),2,true)
	for j in range(6):
		var a=game.clock*(.7+progress)+TAU*j/6.0
		var p=center+Vector2.from_angle(a)*(radius+7)
		game.draw_line(p,p+Vector2.from_angle(a)*12,accent,3,true)
	game.text_at(str(int(round((1-progress)*100)))+"%",center.y+9,40,accent)
	game.text_at(game.trn("Shield","الدرع"),center.y+39,23,accent)
	for bolt in game.preview_bolts:
		var pigment=Color("#ffd36a") if bolt.gold else Color.WHITE
		var head=bolt.p.lerp(center,clampf(bolt.age/.18,0,1))
		var tail=bolt.p.lerp(center,clampf((bolt.age-.065)/.18,0,1))
		if bolt.age<.22:
			game.draw_line(tail,head,Color(accent,.55),12 if bolt.perfect else 7,true)
			game.draw_line(tail,head,pigment,4,true)
		else:
			game.draw_arc(center,radius+(bolt.age-.18)*170,0,TAU,48,Color(accent,clampf(1-bolt.age/.45,0,1)),3,true)
