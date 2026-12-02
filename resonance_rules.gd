extends RefCounted

const NAMES = ["Timing","Reverse","Gravity","Moving target","Twin orbs","Decoy","Broken orbit","Memory","Timed","Tempo","Portal"]
const POOLS = [[0,3,7,1],[2,4,10,0],[5,6,2,8],[7,8,9,3],[10,4,1,6,2,8]]
const ALL = [0,2,4,6,10,3,7,8,5,9,1]
var rng = RandomNumberGenerator.new()
var t = 0.0
var target = 0.4
var speed = 0.15
var width = 0.09
var direction = 1.0
var secondary=-1
var campaign_stage=0
var rule = 0
var ring = 0
var target_ring = 0
var active = 0
var gap = 0.4
var portal = 0.4
var obstacles = []
var age = 0.0
var guard = 0.0
var difficulty = 1
var hits = 0
var misses = 0
var combo = 0
var best_combo = 0
var score = 0
var lives = 3
var perfect = 0
var shield = false
var energy = 100.0
var max_energy = 100.0
var slow = 0.0
var wide = 0.0
var boost = 0.0
var hp = 0
var max_hp = 0
var phase = 0
var goal = 20
var zen = false
var point_multiplier = 1.0
var boss_id = -1
var fail_reason = ""
var battle_time=0.0
var event_name = ""
var event_left = 0.0
var bonus = 0
var portal_used = false
var preview_gold=false
var preview_gold_hits=0
var pursuit=0.0
var pulse_clock=0.0
var attack_limit=0.0
var warning_arc=0.0
var warning_live=false

func orbit_wrap(v):
	return fposmod(v, 1.0)

func distance(a,b):
	return absf(wrapf(a-b,-0.5,0.5))

func ahead(a,b):
	return orbit_wrap((b-a)*direction)

func active_t():
	return orbit_wrap(t + (0.5 if rule == 4 and active == 1 else 0.0))

func dual():
	return rule == 2 or rule == 10

func hit_width():
	return width * (1.45 if wide > 0 else 1.0)

func new_target():
	target_ring = 1-ring if dual() else 0
	for i in range(120):
		var advance=rng.randf_range(0.24,0.67) if i<20 else (i-20)/100.0
		if campaign_stage in [1,2,3,4,5] and i<20:
			advance=rng.randf_range(.16,.38)
		if advance<.14:continue
		var q = orbit_wrap(active_t()+direction*advance)
		if rule == 6 and distance(q,gap)<0.13:
			continue
		if rule == 10 and distance(q,portal)<0.12:
			continue
		var safe = true
		for o in obstacles:
			if o.y == target_ring and distance(q,o.x)<0.12:
				safe = false
		if safe:
			target=q
			break
	age=0.0
	if campaign_stage in [1,2,3,4,5]:
		attack_limit=clampf(ahead(active_t(),target)/maxf(speed,.1)+.65,1.0,2.7)
		warning_arc=orbit_wrap(target+direction*.15)
		warning_live=campaign_stage>=3
	preview_gold=campaign_stage in [2,3,4,5] and hits%4==2
	portal_used=false

func uses(k):
	return rule==k or secondary==k

func set_rule(k):
	rule=k
	secondary=-1
	if campaign_stage>=81 and boss_id<0 or boss_id>=7 and phase>0:
		# Tempo and recall can layer onto a lane or portal without moving its target.
		var accent=9 if (campaign_stage+int(hits/4))%2==0 else 7
		if k!=accent:secondary=accent
	ring=0
	active=0
	obstacles.clear()
	gap=orbit_wrap(t+direction*0.36)
	portal=orbit_wrap(t+direction*0.28)
	if k==2:
		for i in range(1+int(difficulty/2)):
			obstacles.append(Vector2(orbit_wrap(t+direction*(0.34+i*0.23)),i%2))
	new_target()
	guard=0.4

func configure(w,l,d,mode,seed_value):
	rng.seed=seed_value
	campaign_stage=w*20+l if mode=="campaign" else 0
	difficulty=d
	if campaign_stage>0:
		difficulty=stage_difficulty(campaign_stage)
		d=difficulty
	speed=0.125+w*0.009+l*0.0015+d*0.025
	width=maxf(0.036,0.12-d*0.017-l*0.0007)
	lives=[5,3,3,2,2][d]
	if campaign_stage>0:
		var cycle=int((campaign_stage-1)/5)
		speed=0.125+d*0.025+cycle*0.009+float((campaign_stage-1)%5)*0.003
		width=maxf(.032,.12-d*.017-cycle*.0016)
		if campaign_stage>=91:lives=1
	zen=mode=="zen"
	if mode=="nightmare":
		lives=1
	if mode=="survival":
		lives=5
	goal=12+int(l/4)*4 if mode=="campaign" else 25 if mode=="daily" or mode=="secret" else 40 if mode=="weekly" else 12 if mode=="training" or mode=="journey" else 999999
	if campaign_stage in [1,2,3,4,5]:
		goal=[12,15,18,20,24][campaign_stage-1]
		speed=[.29,.34,.38,.42,.46][campaign_stage-1]
		width=[.095,.082,.075,.066,.058][campaign_stage-1]
		lives=3 if campaign_stage<4 else 2
	if mode=="secret":
		difficulty=mini(4,2+int(w/2))
		speed=.19+w*.035
		width=.085-w*.009
		lives=3 if w<3 else 2 if w==3 else 1
		goal=20+w*5
	if mode=="campaign" and l in [10,20]:
		boss_id=int((w*20+l)/10)-1
		max_hp=80+boss_id*11
		hp=max_hp

func fail(reason="timing"):
	if guard>0:
		return ""
	fail_reason=reason
	misses+=1
	combo=0
	guard=0.55
	if shield and campaign_stage<91:
		shield=false
	elif not zen:
		lives-=1
	new_target()
	return "MISS"

func step(dt,holding):
	guard=maxf(0,guard-dt)
	slow=maxf(0,slow-dt)
	wide=maxf(0,wide-dt)
	boost=maxf(0,boost-dt)
	event_left=maxf(0,event_left-dt)
	var factor=1.0
	if holding and energy>0:
		energy=maxf(0,energy-dt*25)
		factor*=0.42
	else:
		energy=minf(max_energy,energy+dt*3)
	if slow>0:
		factor*=0.55
	if event_left>0:
		if event_name=="Freeze":
			factor*=0.7
		if event_name=="Rush":
			factor*=1.2
	if uses(9):
		factor*=1+0.25*sin(age*4)
	if boss_id>=0:
		battle_time+=dt
		var beat=battle_time*(1.0+0.13*boss_id)
		var depth=.04+.012*boss_id+.025*phase
		match boss_id%5:
			0:factor*=1+depth*sin(beat)
			1:factor*=1-depth*pow(sin(beat*.5),2)
			2:factor*=1+depth*sin(beat)*cos(beat*.5)
			3:factor*=1+depth*smoothstep(-.5,.8,sin(beat))
			4:factor*=1+depth*(sin(beat)+.45*sin(beat*2))
	age+=dt
	if campaign_stage in [1,2,3,4,5]:
		pulse_clock+=dt
		factor*=1.0+(.10+campaign_stage*.035)*sin(pulse_clock*(3.0+campaign_stage*.45))
		if age>attack_limit and guard<=0:
			return fail("time")
	var old=t
	var travel=speed*dt*factor
	t=orbit_wrap(t+direction*travel)
	if rule==3:
		target=orbit_wrap(target+dt*0.035)
	if campaign_stage in [3,4,5]:
		target=orbit_wrap(target+dt*.055*sin(pulse_clock*5.0))
		if warning_live and ahead(old,warning_arc)<=travel and guard<=0:
			return fail("time")
	if rule==2:
		for o in obstacles:
			if o.y==ring and ahead(old,o.x)<=travel+0.008 and guard<=0:
				return fail("obstacle")
	if rule==6 and ahead(old,gap)<=travel+0.012 and guard<=0:
		t=orbit_wrap(gap+direction*0.065)
		return fail("gap")
	if rule==8 and age>maxf(3,1.35/speed):
		return fail("time")
	if uses(7) and age>1.4/speed:
		new_target()
	return ""

func tap():
	if guard>0:
		return ""
	var d=distance(active_t(),target)
	var valid=d<=hit_width()/2 and (not dual() or ring==target_ring)
	if rule==2 and not valid:
		ring=1-ring
		guard=0.12
		return "SWITCH"
	if rule==10 and not portal_used and distance(t,portal)<0.045:
		ring=1-ring
		portal_used=true
		guard=0.12
		return "PORTAL"
	if rule==6 and ahead(t,gap)>0.025 and ahead(t,gap)<0.14:
		t=orbit_wrap(gap+direction*0.065)
		guard=0.12
		return "JUMP"
	if not valid:
		return fail()
	hits+=1
	if preview_gold:
		preview_gold_hits+=1
		bonus+=5
		score+=75
	combo+=1
	best_combo=maxi(best_combo,combo)
	var p=d<hit_width()*0.16
	if p:
		perfect+=1
	score+=int(10*minf(10,1+floorf(combo/3.0))*(1.5 if p else 1.0)*point_multiplier*(2 if boost>0 or (event_left>0 and event_name=="Fever") else 1))
	energy=minf(max_energy,energy+12)
	speed=minf(0.56,speed+0.0025)
	width=maxf(0.032,width-0.0006)
	if hp>0:
		hp=maxi(0,hp-(15 if p else 10))
		phase=0 if hp>max_hp*0.65 else 1 if hp>max_hp*0.3 else 2
	if rule==4:
		active=1-active
	if rule==1 or (campaign_stage in [2,3,4,5] and hits%3==0):
		direction=-direction
	if hits%5==0:
		bonus+=2
	if event_left>0 and event_name=="Treasure":
		bonus+=1
	new_target()
	guard=0.1
	return "PERFECT" if p else "GOOD"

static func stage_difficulty(n):
	if n>=81:return 4
	return [0,1,1,2,4][(n-1)%5]
