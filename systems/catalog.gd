extends RefCounted

const RULES=[
	["التوقيت","Timing","المس عند التقاء الكرة بالهدف","Tap as the orb enters the target"],
	["الانعكاس","Reversal","تنعكس الحركة بعد كل إصابة","Each hit reverses direction"],
	["الجاذبية","Gravity","المس خارج الهدف لتبديل المدار","Tap outside the target to switch lanes"],
	["الهدف المتحرك","Drift","تتبّع القوس المتحرك ثم المسه","Follow the moving arc, then tap"],
	["الكرتان","Twins","تبادل الأدوار مع الكرة المضيئة","Follow the brighter orb after each hit"],
	["الخداع","Mirage","أصب القوس المضيء ذا الخط الأبيض","Aim for the arc with a white center"],
	["المسار المتقطع","Fracture","المس قبل الفجوة للقفز فوقها","Tap just before the gap to leap"],
	["الذاكرة","Echo","تذكّر موضع القوس قبل اختفائه","Remember the arc before it fades"],
	["الوقت المحدود","Countdown","أصب الهدف قبل انطفاء الحلقة","Hit before the timer ring drains"],
	["الإيقاع","Tempo","راقب تغيّر السرعة قبل اللمس","Watch the rhythm before tapping"],
	["البوابات","Portal","المس عند البوابة لتبديل المدار","Tap inside the portal to change lanes"]
]
const ORBS=["الرنين","اللهب","الجليد","الطيف","الشمس","الفراغ","اللؤلؤ","اليشم","الياقوت","الكهرمان","المستعر","القمر","المذنّب","الكوارتز","الشفق","المحيط","الوهج","السديم","الكسوف","المنشور"]
const BOSSES=[
	["مرآة الصدى","Echo Mirror",0,1,3],["حارس المدار","Orbit Keeper",2,10,2],
	["توأما البلور","Crystal Twins",4,3,4],["ناسج السراب","Mirage Weaver",5,7,5],
	["كاسر المسار","Rift Breaker",6,1,6],["حافظ الزمن","Time Keeper",7,8,7],
	["قلب الإيقاع","Rhythm Heart",9,4,9],["حارس العبور","Gate Keeper",10,2,10],
	["طيف المنشور","Prism Wraith",3,5,6],["الرنين الأخير","Last Resonance",1,9,10]
]
const CHAPTERS=[[0,1],[2,0,1],[3,4,0],[5,2,3],[6,1,5],[7,8,6],[9,3,8],[10,2,9],[4,7,10,5],[6,9,10,8,4]]
const SECRET_RULES=[[7,1],[2,6],[5,4],[8,9],[10,3]]
const THEME_NAMES=[["اللؤلؤ","Pearl"],["البلور البنفسجي","Amethyst"],["الفيروز","Turquoise"],["الشفق الدافئ","Afterglow"]]
const MODES=[
	["survival","البقاء","Survival","خمس فرص لأطول جولة","Five lives to last as long as possible"],
	["nightmare","الكابوس","Nightmare","حياة واحدة وسرعة عالية","One life at expert speed"],
	["daily","التحدي اليومي","Daily challenge","٢٥ إصابة في مسار اليوم","25 hits on today's course"],
	["weekly","التحدي الأسبوعي","Weekly challenge","٤٠ إصابة في مسار الأسبوع","40 hits on this week's course"],
	["zen","الاسترخاء","Relax","تتبّع الرنين دون خسارة","Follow the orbit without losing lives"],
	["journey","الرحلة المجهولة","Expedition","ست محطات وقرارات متتابعة","Six encounters with branching choices"],
	["training","التدريب","Practice","اختر مهارة وتدرّب عليها","Choose a mechanic to practice"]]
const POWERS=[["الدرع","Shield"],["إبطاء الزمن","Slow time"],["توسيع الهدف","Widen arc"],["مضاعفة النقاط","Double score"]]
const POWER_ICONS=["◇","◷","↔","×2"]
const FEEDBACK={"GOOD":["إصابة","Hit"],"PERFECT":["إصابة مثالية","Perfect"],"MISS":["فاتك التوقيت","Missed timing"],"SWITCH":["تبديل المدار","Lane switch"],"PORTAL":["عبور","Transit"],"JUMP":["قفزة","Leap"],"Fever":["تضاعف النقاط","Double points"],"Freeze":["تباطؤ","Freeze"],"Treasure":["كنز","Treasure"],"Rush":["تسارع","Rush"]}
