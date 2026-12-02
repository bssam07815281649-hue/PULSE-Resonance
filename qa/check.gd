extends SceneTree

const Rules=preload("res://resonance_rules.gd")
const Profile=preload("res://systems/profile.gd")
var failures=[]
var checks=0
func check(value,context):
	checks+=1
	if not value:
		failures.append(context)
		push_error(context)

func _initialize():call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	g.profile_path="user://qa-"+str(Time.get_ticks_usec())+".json"
	root.add_child(g)
	await process_frame
	g.rng.seed=1037
	g.data.sound=false
	g.data.music=0
	for difficulty in range(5):
		g.data.difficulty=difficulty
		for n in range(100):
			g.start_game("campaign",int(n/20),n%20+1,true)
			var r=g.r
			check(r.max_hp>0 if n%10==9 else r.max_hp==0,"boss placement "+str(n))
			var limit=0
			while g.state=="game" and limit<60000:
				limit+=1
				if g.transition>0:g._process(.033);continue
				var event=r.step(1./90,false)
				if event=="MISS":break
				if r.guard>0:continue
				if r.rule==2 and r.ring!=r.target_ring and not r.obstacles.any(func(o):return o.y==r.target_ring and (r.ahead(r.t,o.x)<.11 or r.distance(r.t,o.x)<.035)):r.tap()
				elif r.rule==2 and r.obstacles.any(func(o):return o.y==r.ring and r.ahead(r.t,o.x)<.045):r.tap()
				elif r.rule==10 and not r.portal_used and r.distance(r.t,r.portal)<.035:r.tap()
				elif r.rule==6 and r.ahead(r.t,r.gap)<.11 and r.ahead(r.t,r.gap)>.045:r.tap()
				elif r.distance(r.active_t(),r.target)<r.hit_width()*.32 and (not r.dual() or r.ring==r.target_ring):g.play_tap()
			check(g.state=="result" and g.won,"stage completion "+str(n+1)+" rule "+str(r.rule))
	for k in range(8):
		check(g.paths[k].size()==361 and g.sample(0,k).distance_to(g.sample(1,k))<.001,"closed orbit")
	for i in range(20):
		g.data.orb=i
		g.start_game("training",0,1,true)
		check(g.r.energy>0,"orb "+str(i))
	for i in range(11):
		g.training=i
		g.start_game("training",0,1,true)
		check(g.r.rule==i,"training mechanic")
	for entry in g.Catalog.MODES:
		g.start_game(entry[0],0,1,true)
		check(g.r.goal>0,"mode "+entry[0])
	for i in range(4):
		g.action("power:"+str(i))
		check(i in g.used,"power")
	for i in range(5):
		g.start_game("secret",i,15,true)
		check(g.rule_for(4)==g.Catalog.SECRET_RULES[i][1],"secret")
	var file="user://qa-profile.json"
	var old={"gems":73,"owned":[0,3],"orb":3,"arabic":false,"stars":{"0:2":3}}
	Profile.write(old,file)
	var migrated=Profile.read(g.default_data,file)
	check(migrated.gems==73 and migrated.orb==3 and not migrated.arabic and migrated.stars["0:2"]==3 and migrated.schema==2,"legacy migration")
	Profile.write(migrated,file)
	var f=FileAccess.open(file,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	check(Profile.read(g.default_data,file).gems==73,"backup recovery")
	for path in [file,file+".bak"]:DirAccess.remove_absolute(path)
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(g.profile_path+suffix):DirAccess.remove_absolute(g.profile_path+suffix)
	g.free()
	print("Checks: ",checks," | failures: ",failures.size())
	quit(1 if failures else 0)
