extends RefCounted

static func render(game):
	var s=game.size_screen()
	if s.x<1:return
	game.art.theme(int(game.data.theme))
	game.art.background.position=-game.position
	game.art.background.size=game.get_viewport_rect().size
	game.art.background.visible=true
	game.art.core.visible=false
	game.art.near_ring.visible=false
	game.art.satellite.visible=false
	game.art.veil.visible=false
	game.art.veil.z_index=1
	game.art.core.z_index=0
	game.art.near_ring.z_index=0
	game.buttons.clear()
	game.art.background.material.set_shader_parameter("reveal",-0.3 if game.state=="intro" and game.impact<0 else 4.0)
	game.art.background.material.set_shader_parameter("reveal_origin",(game.reveal_origin+game.position)/game.get_viewport_rect().size)
	match game.state:
		"intro":show_intro(game)
		"menu":show_menu(game)
		"game":show_game(game)
		"pause":show_pause(game)
		"result":show_result(game)
		"setup":show_setup(game)
		"special":show_special(game)
		"shop":show_shop(game)
		"lab":show_lab(game)
		"powers":show_powers(game)
		"missions":show_missions(game)
		"stats":show_stats(game)
		"stage_stats":show_stage_stats(game)
		"milestones":show_milestones(game)
		"leaderboard":show_leaderboard(game)
		"achievements":show_achievements(game)
		"settings":show_settings(game)
		"confirm_reset":show_confirm_reset(game)
		"difficulty":show_difficulty(game)
		"endless_difficulty":show_endless_difficulty(game)
		"modes":show_modes(game)
		"training":show_training(game)
		"journey":show_journey(game)

static func show_intro(game):
	var s=game.size_screen()
	var p=Vector2(s.x/2,s.y*.383)
	var rad=minf(s.x*.177,s.y*.109)
	if game.impact<0:
		game.draw_core(p,rad)
	else:
		show_menu(game)
		game.buttons.clear()
		var age=game.clock-game.impact
		game.art.veil.visible=true
		game.art.veil.position=-game.position
		game.art.veil.size=game.get_viewport_rect().size
		game.art.veil.material.set_shader_parameter("veil_only",true)
		game.art.veil.material.set_shader_parameter("reveal",age*1.9)
		game.art.veil.material.set_shader_parameter("reveal_origin",(game.reveal_origin+game.position)/game.get_viewport_rect().size)
		game.art.core.z_index=2
		game.art.near_ring.z_index=3
	var tilt=-.31+.055*sin(game.clock*.36)
	var a=game.clock*.56
	var satellite=p+Vector2(cos(a)*rad*1.66,sin(a)*rad*.47).rotated(tilt)
	game.art.orbit_player(satellite,20,int(game.data.orb),game.clock)
	game.art.satellite.z_index=4 if sin(a)>=0 else -1
	if game.impact>=0 and sin(a)<0:game.art.satellite.z_index=1
	if game.impact>=0 and sin(a)<0:game.art.satellite.z_as_relative=true
	if game.impact>=0 and sin(a)<0:game.art.satellite.z_index=1
	if game.impact>=0 and sin(a)<0:game.art.veil.z_index=1
	if game.impact>=0:
		var elapsed=game.clock-game.impact
		for j in range(3):
			var age_wave=elapsed-j*.16
			if age_wave>0:game.draw_arc(game.reveal_origin,age_wave*s.y*.75,0,TAU,96,Color(1,1,1,maxf(0,1-age_wave)*.28),2.0,true)

static func show_menu(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	game.panel(Rect2(s.x*.055,s.y*.032,68,62),"☰","setup")
	game.panel(Rect2(s.x*.845,s.y*.032,68,62),"⚙","settings")
	game.text_at(game.trn("Pulse Resonance","نبض الرنين"),s.y*.143,78)
	game.text_at("P U L S E   :   R E S O N A N C E",s.y*.184,22,c)
	game.draw_core(Vector2(s.x/2,s.y*.383),minf(s.x*.177,s.y*.109))
	game.draw_stage_strip(s,c)
	game.panel(Rect2(s.x*.085,s.y*.767,s.x*.83,s.y*.089),game.trn("Play stage ","ابدأ المرحلة ")+str(game.selected_stage),"stage_start",c,"",game.stage_unlocked(game.selected_stage))
	game.panel(Rect2(s.x*.085,s.y*.877,s.x*.83,s.y*.077),game.trn("Endless play","اللعب اللانهائي"),"endless")

static func show_game(game):
	game.draw_game()

static func show_pause(game):
	game.header(game.trn("Paused","توقف مؤقت"))
	game.row_button(1,game.trn("Resume","متابعة"),"resume")
	game.row_button(2,game.trn("Retry","إعادة المحاولة"),"retry")
	game.row_button(3,game.trn("Tools","الأدوات"),"setup")
	game.row_button(4,game.trn("Home","الرئيسية"),"home")

static func show_result(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	var dy=22*exp(-game.result_age*7)
	game.text_at(game.trn("Stage clear","اكتملت المرحلة") if game.won else game.trn("Round complete","انتهت الجولة"),s.y*.14+dy,48)
	game.text_at(str(game.r.score),s.y*.26+dy,90)
	var shown=mini(game.result_stars,int(game.result_age/.32))
	game.text_at("★".repeat(shown)+"☆".repeat(3-shown),s.y*.33+dy,54,c)
	game.text_at(game.performance_label(),s.y*.19+dy,32,c)
	if game.won and game.result_age<1.8:
		for j in range(3):
			var age=game.result_age-j*.22
			if age>0:game.draw_arc(Vector2(s.x/2,s.y*.29),40+age*190,0,TAU,96,Color(c,maxf(0,1-age/1.4)*.22),2,true)
	game.text_at(game.trn("Hits  ","الإصابات  ")+str(game.r.hits)+"     "+game.trn("Perfect  ","المثالية  ")+str(game.r.perfect),s.y*.41,32)
	game.text_at(game.trn("Best chain  ","أفضل سلسلة  ")+str(game.r.best_combo),s.y*.46,28)
	game.text_at(game.trn("Crystals  +","البلورات  +")+str(game.reward),s.y*.52,32,c)
	if game.new_record:game.text_at(game.trn("New record!","رقم قياسي جديد!"),s.y*.548,24,c)
	if game.won and game.mode=="campaign" and not game.practice:
		var n=game.world*20+game.level
		var notice=game.trn("Next stage unlocked","تم فتح المرحلة التالية") if game.unlocked_stage==n+1 else ""
		if n%10==0 and game.milestone_earned(n):notice=game.trn("Milestone badge","شارة إنجاز")+ " "+str(n)+" ★"
		if notice!="" and game.result_age>.65:game.text_at(notice,s.y*.578,24,c)
	game.row_button(4,game.trn("Continue","التالي"),"next","",game.result_age>=1.1 and game.won and ((game.mode=="campaign" and game.selected_stage<100 and not game.practice) or (game.mode=="journey" and game.journey_depth<6)))
	game.row_button(5,game.trn("Retry","إعادة المحاولة"),"retry")
	game.row_button(6,game.trn("Home","الرئيسية"),"home")

static func show_setup(game):
	game.header(game.trn("Tools","الأدوات"))
	var items=[["modes","أنماط اللعب","Play modes"],["shop","كرات الطاقة","Orb gallery"],["powers","تجهيز القدرات","Loadout"],["lab","مختبر التطوير","Upgrade lab"],["missions","المهمات","Missions"],["stats","سجل الرنين","Records"],["special","الزعماء والأسرار","Bosses and secrets"],["settings","الإعدادات","Settings"]]
	for i in items.size():game.row_button(i,items[i][1 if game.data.arabic else 2],items[i][0])

static func show_special(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	game.header(game.trn("Bosses and secrets","الزعماء والأسرار"))
	for i in range(5):
		for j in range(2):
			var idx=i*2+j
			game.panel(Rect2(s.x*(.06+j*.45),s.y*(.15+i*.105),s.x*.425,s.y*.083),game.label(game.Catalog.BOSSES[idx]),"trainboss:"+str(idx),c,game.trn("Stage ","المرحلة ")+str((idx+1)*10))
	game.text_at(game.trn("Secret stages","المراحل السرية"),s.y*.74,34)
	for i in range(5):
		game.panel(Rect2(s.x*(.055+i*.18),s.y*.79,s.x*.16,s.y*.08),str(i+1),"hidden:"+str(i),c,"★" if i in game.data.secrets else "◇",game.secret_available(i))
	game.text_at(game.trn("Earn three stars on stages 5, 25, 45, 65 or 85","اجمع ثلاث نجوم في المراحل ٥ أو ٢٥ أو ٤٥ أو ٦٥ أو ٨٥"),s.y*.91,23,c)
	game.text_at(game.trn("Five rare trials · increasing rewards","خمسة تحديات نادرة · مكافآت متصاعدة"),s.y*.95,22,c)

static func show_shop(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	game.header(game.trn("Orb gallery","كرات الطاقة"))
	game.draw_core(Vector2(s.x*.5,s.y*.35),s.x*.16,game.gallery)
	game.panel(Rect2(s.x*.06,s.y*.33,70,64),"‹","gallery:-1")
	game.panel(Rect2(s.x*.84,s.y*.33,70,64),"›","gallery:1")
	game.text_at(game.Catalog.ORBS[game.gallery] if game.data.arabic else game.BALLS[game.gallery],s.y*.56,55)
	game.text_at(game.orb_perk(game.gallery),s.y*.63,30,c)
	game.text_at(game.trn("Crystals  ","رصيد البلورات  ")+str(game.data.gems),s.y*.72,30)
	var buy=game.trn("Equipped","مجهزة") if game.data.orb==game.gallery else game.trn("Equip","تجهيز") if game.gallery in game.data.owned else game.trn("Unlock  ◇ ","شراء  ◇ ")+str(game.COSTS[game.gallery])
	game.row_button(6,buy,"buy","",game.gallery!=game.data.orb and (game.gallery in game.data.owned or game.data.gems>=game.COSTS[game.gallery]))

static func show_lab(game):
	game.header(game.trn("Upgrade lab","مختبر التطوير"))
	var names=[["عرض الهدف","Target width"],["سعة الطاقة","Energy capacity"],["مكافأة الجولة","Round rewards"]]
	for i in range(3):
		var price=40*(int(game.data.up[i])+1)
		game.row_button(i,game.label(names[i]),"up:"+str(i),str(game.data.up[i])+" / 5     ◇ "+str(price),game.data.up[i]<5 and game.data.gems>=price)
	var lvl=int(game.data.orb_levels[int(game.data.orb)])
	game.row_button(4,game.trn("Orb focus","تركيز الكرة"),"orb_up",str(lvl)+" / 5     ◇ "+str(lvl*30),lvl<5 and game.data.gems>=lvl*30)

static func show_powers(game):
	game.header(game.trn("Loadout","تجهيز القدرات"))
	for i in range(4):
		game.row_button(i,game.Catalog.POWER_ICONS[i]+"  "+game.label(game.Catalog.POWERS[i]),"select_power:"+str(i),game.trn("Equipped","مجهزة") if i in game.data.powers else game.trn("Equip","اختيار"))

static func show_missions(game):
	game.header(game.trn("Missions","المهمات"))
	var vals=[game.data.daily_hits,game.data.daily_combo,game.data.daily_worlds.size(),game.data.daily_boss,game.data.week_hits]
	var goals=[30,15,3,1,200]
	var names=[["ثلاثون إصابة اليوم","30 hits today"],["سلسلة من ١٥ إصابة","15-hit chain"],["أصب في ثلاثة قطاعات","Hit in three sectors"],["اهزم زعيماً دون قدرة","Beat a boss without powers"],["٢٠٠ إصابة هذا الأسبوع","200 hits this week"]]
	for i in range(5):
		var claimed=game.data.week_claim if i==4 else i in game.data.claimed
		game.row_button(i,game.label(names[i]),"claim:"+str(i),game.trn("Collected","تم الاستلام") if claimed else str(vals[i])+" / "+str(goals[i]),vals[i]>=goals[i] and not claimed)

static func show_stats(game):
	var s=game.size_screen()
	game.header(game.trn("Records","سجل الرنين"))
	var keys=["hits","perfect","combo","runs","bosses","journeys","best","xp"]
	var names=[["الإصابات","Hits"],["الإصابات المثالية","Perfect hits"],["أفضل سلسلة","Best chain"],["الجولات","Rounds"],["انتصارات الزعماء","Boss victories"],["الرحلات المكتملة","Expeditions"],["الرقم القياسي","High score"],["الخبرة","Experience"]]
	for i in keys.size():game.text_at(game.label(names[i])+"    "+str(game.data[keys[i]]),s.y*(.18+i*.075),31)
	game.panel(Rect2(s.x*.06,s.y*.81,s.x*.42,s.y*.081),game.trn("Achievements","الإنجازات"),"achievements")
	game.panel(Rect2(s.x*.52,s.y*.81,s.x*.42,s.y*.081),game.trn("High scores","أفضل النتائج"),"leaderboard")
	game.panel(Rect2(s.x*.06,s.y*.905,s.x*.42,s.y*.065),game.trn("Stage accuracy","دقة المراحل"),"stage_stats")
	game.panel(Rect2(s.x*.52,s.y*.905,s.x*.42,s.y*.065),game.trn("Badges","الشارات"),"milestones")

static func show_leaderboard(game):
	var s=game.size_screen()
	game.header(game.trn("High scores","أفضل النتائج"))
	var modes=[["campaign","المراحل","Campaign"],["endless","اللانهائي","Endless"],["secret","الأسرار","Secrets"]]+game.Catalog.MODES
	for i in range(modes.size()):
		var entry=modes[i]
		game.text_at(entry[1 if game.data.arabic else 2]+"    "+str(game.data.records.get(entry[0],0)),s.y*(.18+i*.077),30)

static func show_achievements(game):
	game.header(game.trn("Achievements","الإنجازات"))
	var goals=[1,100,15,10,20]
	var values=[game.data.runs,game.data.perfect,game.data.combo,game.data.bosses,game.data.owned.size()]
	var names=[["النبضة الأولى","First pulse"],["مئة مثالية","Perfect hundred"],["رنين متصل","Unbroken echo"],["قاهر الزعماء","Boss master"],["جامع البلورات","Collector"]]
	for i in goals.size():game.row_button(i,game.label(names[i]),"",str(mini(values[i],goals[i]))+" / "+str(goals[i])+"   "+("★" if values[i]>=goals[i] else "◇"),false)

static func show_settings(game):
	game.header(game.trn("Settings","الإعدادات"))
	game.row_button(0,game.trn("Appearance","المظهر"),"theme",game.label(game.Catalog.THEME_NAMES[int(game.data.theme)]))
	game.row_button(1,game.trn("Language","اللغة"),"toggle:arabic",game.trn("English","العربية"))
	game.row_button(2,game.trn("Music","الموسيقى"),"cycle:music",str(game.data.music*25)+"%")
	game.row_button(3,game.trn("Effects volume","صوت المؤثرات"),"cycle:volume",str(game.data.volume*25)+"%")
	game.row_button(4,game.trn("Vibration","الاهتزاز"),"toggle:vibration",game.trn("On","تشغيل") if game.data.vibration else game.trn("Off","إيقاف"))
	game.row_button(5,game.trn("Visual quality","جودة الرسوم"),"quality",game.label([["منخفضة","Low"],["متوسطة","Medium"],["عالية","High"]][int(game.data.quality)]))
	game.row_button(6,game.trn("Difficulty","الصعوبة"),"difficulty",game.difficulty_name(int(game.data.difficulty)))
	game.row_button(7,game.trn("Reset progress","تصفير التقدم"),"confirm_reset")

static func show_confirm_reset(game):
	game.header(game.trn("Reset all progress?","تصفير كل التقدم؟"))
	game.row_button(2,game.trn("Keep progress","الاحتفاظ بالتقدم"),"back")
	game.row_button(3,game.trn("Erase saved progress","مسح التقدم المحفوظ"),"erase")

static func show_difficulty(game):
	game.header(game.trn("Difficulty","الصعوبة"))
	for i in range(5):game.row_button(i,game.difficulty_name(i),"diff:"+str(i),"✓" if game.data.difficulty==i else "")

static func show_modes(game):
	game.header(game.trn("Play modes","أنماط اللعب"))
	for i in game.Catalog.MODES.size():
		var m=game.Catalog.MODES[i]
		game.row_button(i,m[1 if game.data.arabic else 2],"mode:"+m[0],m[3 if game.data.arabic else 4])

static func show_training(game):
	var s=game.size_screen()
	game.header(game.trn("Practice","التدريب"))
	for i in range(11):game.panel(Rect2(s.x*(.06+(i%2)*.45),s.y*(.17+int(i/2)*.115),s.x*.425,s.y*.09),game.label(game.Catalog.RULES[i]),"train:"+str(i))

static func show_journey(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	game.header(game.trn("Expedition","الرحلة المجهولة"))
	game.text_at(str(game.journey_depth+1)+" / 6     ♥ "+str(game.journey_life),s.y*.22,32,c)
	if game.journey_depth==5:game.row_button(2,game.trn("Final boss","الزعيم الأخير"),"route:boss")
	else:
		game.row_button(2,game.trn("Encounter","مواجهة"),"route:fight")
		game.row_button(3,game.trn("Elite encounter","مواجهة النخبة"),"route:elite")
		game.row_button(4,game.trn("Rest","استراحة") if game.journey_life<5 else game.trn("Treasure","كنز"),"route:rest" if game.journey_life<5 else "route:treasure")

static func show_endless_difficulty(game):
	game.header(game.trn("Endless difficulty","صعوبة اللعب اللانهائي"))
	for j in range(4):
		var i=[0,1,2,4][j]
		game.row_button(j+1,game.difficulty_name(i),"endless_diff:"+str(i))

static func show_stage_stats(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	game.header(game.trn("Stage accuracy","دقة المراحل"))
	for i in range(10):
		var n=game.accuracy_page*10+i+1
		var a=game.stage_accuracy(n)
		var value="—" if a<0 else str(int(round(a*100)))+"%"
		game.text_at(game.trn("Stage ","المرحلة ")+str(n)+"     "+value,s.y*(.17+i*.061),29,c)
	game.panel(Rect2(s.x*.07,s.y*.82,s.x*.23,s.y*.075),"‹","accuracy_page:-1",c,"",game.accuracy_page>0)
	game.text_at(str(game.accuracy_page+1)+" / 10",s.y*.86,28,c)
	game.panel(Rect2(s.x*.70,s.y*.82,s.x*.23,s.y*.075),"›","accuracy_page:1",c,"",game.accuracy_page<9)

static func show_milestones(game):
	var s=game.size_screen()
	var c=game.art.palette[2]
	game.header(game.trn("Journey badges","شارات الرحلة"))
	for i in range(10):
		var n=(i+1)*10
		var earned=game.milestone_earned(n)
		var x=s.x*(.065+(i%2)*.45)
		var y=s.y*(.16+int(i/2)*.14)
		game.panel(Rect2(x,y,s.x*.42,s.y*.115),("★ " if earned else "◇ ")+str(n),"",c,game.trn("Earned","مكتسبة") if earned else game.trn("Locked","مقفلة"),earned)
