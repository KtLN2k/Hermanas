extends RefCounted
## The people met on the way. They never fight beside the sisters: each has a story of their own to be helped with,
## leaves a keepsake that goes on helping, and then lives somewhere in the kingdom, with something new to say.
## S.flags "friend:<n>" is 1 once their story is told. The stories are in tales_book.gd and friends_book.gd.
const DB=preload("res://src/realm/db.gd")
const K=preload("res://src/realm/kit.gd")
const ALL=[6,3,11,7,9,4,8,5,10,12]            # in the order in which they are usually met
## [the keepsake, what it does, its picture, [map, x, y], where that is]
const KEEP={
3:["הסמל מהמגן של איתן","כל קרב נפתח עם מגן קטן לכולכן.","loot/b30.webp",["village",1500,560],"בשער הצפוני של הכפר"],
4:["גחלת שלא שורפת","6% יותר כוח לכולכן.","loot/d20.webp",["smithy",470,650],"בנפחיית הגחלת"],
5:["פתית שלא נמס","היצורים מתחילים כל קרב לאט יותר.","loot/d21.webp",["village",1430,1250],"ליד המזרקה"],
6:["הצליל הראשון","2% חיים בכל תור לכולכן.","loot/b33.webp",["inn",760,570],"בפונדק הגבעה"],
7:["פקק של חכה","20% יותר מטבעות.","gear/7_0_5.webp",["village",2830,1880],"ליד הבריכה המזרחית"],
8:["עששית כיס","8% יותר חיים לכולכן.","gear/8_0_5.webp",["village",1130,1470],"בשביל הפנסים של הכפר"],
9:["נוצה של ברק","4% יותר פגיעות מדויקות.","loot/c17.webp",["hall",620,570],"בהיכל השקד"],
10:["אבן שיושבת טוב ביד","8% יותר הגנה לכולכן.","loot/b11.webp",["bakery",560,600],"במאפייה, ליד הסיר"],
11:["העדשה הקטנה","חולשה של כל יצור נראית מיד.","gear/11_0_5.webp",["market",930,620],"באוהל השוק"],
12:["צל נוסף","5% יותר סיכוי להתחמק.","npc/shade.webp",["home",700,640],"בבית שלכן"]}
## What they say at home: right after they came, when the way is half done, and when the star is home.
const LINES={
3:[[["3","השער פתוח. אני עדיין שומר עליו, אבל עכשיו עם כיסא."],["3","אביגיל, אם תראו את האריה, תגידו לו שאני ישן בלילות."]],[["3","ראיתי מכאן את ההר מעשן. אם תצטרכו מישהו שיעמוד במקום אחד הרבה זמן, אתן יודעות איפה אני."]],[["3","מאז שהכוכב חזר, אף אחד לא מנסה לפרוץ. אני קצת מתגעגע. אל תספרו."]]],
4:[[["4","הנפח נתן לי עבודה! האש שלי מחזיקה את הכבשן, והיא אפילו לא נעלבת."],["1","ומה נשרף היום?"],["4","רק הסינר שלו. הוא אומר שזה שיפור."]],[["4","ההר מצפון רועם בלילות. זאת לא אש כועסת. זאת אש שמישהו שכח להגיד לה לילה טוב."]],[["4","הדלקנו את כל הפנסים בחזרה, אני והקטנה. שום גשר לא נפגע!"]]],
5:[[["5","המזרקה לא קופאת כשאני לידה. בדקתי. שבע פעמים."],["2","אתה מדבר הרבה היום."],["5","עשרים ואחת מילים. עכשיו עשרים ושבע."]],[["5","בפסגות יש קול אחד שלא ענו לו. אני מכיר את השקט הזה. אל תפחדו ממנו."]],[["5","הילדים כאן בנו איש שלג וקראו לו שלגון. סוף סוף מישהו שמבין אותי."]]],
6:[[["6","בפונדק ישנים טוב יותר כשיש שיר. גם אם מזייפים. במיוחד אם מזייפים."],["dudido","למה היא מסתכלת עליי?"]],[["6","לילי שרה חרישי בלילות האחרונים. בחצי טון נמוך מדי. ככה שרים כשיש סוד."]],[["6","כתבתי שיר על שלוש אחיות. הוא לא נגמר. בכוונה."]]],
7:[[["7","ששש."],["1","יש דג?"],["7","לא. יש ברווז. הוא חושב שאני דג."]],[["7","המים בבריכה רעדו שלוש פעמים הלילה. משהו גדול מתהפך מתחת לאדמה."]],[["7","תפסתי. סוף סוף. היה לו מבט חכם, אז שחררתי."]]],
8:[[["8","שמונה פנסים בכפר, ואף אחד לא ספר אותם לפניי. עכשיו הם יודעים שהם שמונה."]],[["8","כשתלכו למקום חשוך, תספרו צעדים בקול. החושך אוהב כשסופרים לו."]],[["8","הלילה כיביתי פנס אחד. בכוונה. רצינו לראות את לילי טוב יותר."]]],
9:[[["9","ההיכל הזה קטן מהארמון שלי בארבע מאות חדרים. זה נפלא. מוצאים כאן אנשים."],["dudido","קראא. הבז אכל לי את הגרעינים."]],[["9","ברק עף עד קצה הדף וחזר בלי נוצה אחת. יש שם מישהו שאוסף דברים שנופלים."]],[["9","ביקשו ממני לנאום. אמרתי ״תודה״ וישבתי. מחאו כפיים רבע שעה."]]],
10:[[["10","מרק. שבי. אכלי. …בבקשה. סליחה. בבקשה."],["2","הוא טעים."],["10","זה הסלע. שמים אבן אחת בתחתית, ומוציאים לפני שמגישים."]],[["10","האדמה זזה. אני מכיר אדמה. היא לא כועסת, היא מתמתחת. תתרחקו מקירות."]],[["10","אח שלי בא לבקר. רבנו על המלח. היה ערב מצוין."]]],
11:[[["11","בשוק מוכרים הכול לפי משקל. אני מנסה להסביר להם שיש דברים ששוקלים בעיניים."]],[["11","בדקתי את החותמות שלכן בעדשה. בפנים, בכל אחת, יש אותו סדק קטן. כאילו מישהו החזיק אותן חזק מדי."]],[["11","החותמות שלמות עכשיו. הסדק נשאר. ככה יודעים שהן אמיתיות."]]],
12:[[["12","הבית שלכן שקט כשאתן לא כאן. אני שומר על הצורה של המיטות."],["2","לילה, אתה יכול גם לשכב בהן."],["12","…באמת?"]]]}
## The people of the houses on the way (guests_book.gd), by their place in DB.NPC and a hundred: the story, the keepsake,
## what it does, its picture, and where they live.
const GUEST={
123:["tea","כפתור רזרבי","ריפוי חזק יותר ב־10%.","res://art/button.webp","בבית התות שבחורש"],
124:["shyflower","עלה כותרת כחול","8% יותר מאנה לכולכן.","res://art/blue.webp","בחממה שבגן"],
125:["shywell","אבן קרירה","הולכות מהר יותר ב־6%.","loot/b11.webp","בנווה שבמדבר"],
126:["littlewave","קשר של ימאים","קשר הלב מתמלא מהר יותר ב־15%.","res://art/spool.webp","במגדלור שעל החוף"],
127:["yawns","פיהוק בצנצנת","2 מאנה בכל תור לכולכן.","res://art/cloud.webp","בספריית הלילה שביער"],
128:["sheep","צמר שמחמם מבפנים","5% יותר חיים לכולכן.","res://art/cushion.webp","בבקתה שבפסגות"],
129:["wings","נוצה שלא סופרים","3% יותר סיכוי להתחמק.","res://art/feather.webp","על הר הגחלת"],
130:["goldfish","בועה הפוכה","5% יותר מזל במציאות.","res://art/bubble.webp","במגדלור, ליד החלון"]}
static func met(g,who:int)->bool:return int(g.S.flags.get("friend:%d"%who,0))>0 if who<100 else int(g.S.flags.get("tale:"+GUEST[who][0],0))==2
static func name_of(who:int)->String:return DB.speaker(str(who))
## [the keepsake, what it does, its picture, where they are]
static func card(who:int)->Array:
	if who>=100:return GUEST[who].slice(1)
	var q=KEEP[who]
	return [q[0],q[1],q[2],q[4]]
static func tint(who:int)->Color:return Color(DB.TINT[who]) if who<100 else Color(["#f08fb4","#7fb2e6","#ffb35c","#5fcdb4","#8a78d8","#c79a6b","#ff8fb8","#6fc3ea"][who-123])
static func gave(g,who:int):
	var q=GUEST[who]
	g.fill_caps()
	g.store()
	g.show_found("מתנה מ%s"%name_of(who),[[q[3],q[1],tint(who),1]],func():
		g.toast(q[2],q[3])
		g.toast("%s: %s"%[name_of(who),q[4]],"npc/%d.webp"%(who-100)))
## Everyone who can sit by the fire: the sisters who are here, and the people who were helped.
static func known(g)->Array:return g.joined()+ALL.filter(func(i):return met(g,i))
static func share(g,stats:Dictionary):
	for q in [[4,"atk",1.06],[8,"hp",1.08],[10,"def",1.08]]:if met(g,q[0]):stats[q[1]]*=q[2]
	if met(g,6):stats.hpregen+=.02
	if met(g,7):stats.coins+=.2
	if met(g,9):stats.crit+=.04
	if met(g,12):stats.dodge+=.05
	if met(g,123):stats.healing+=.1
	if met(g,124):stats.mp*=1.08
	if met(g,125):stats.walk+=.06
	if met(g,126):stats.bond+=.15
	if met(g,127):stats.mpregen+=2
	if met(g,128):stats.hp*=1.05
	if met(g,129):stats.dodge+=.03
	if met(g,130):stats.luck+=.05
## Somebody was helped: the keepsake, and where they can be found from now on.
static func meet(g,who:int,then:=Callable()):
	g.S.flags["friend:%d"%who]=1
	var q=KEEP[who]
	g.fill_caps()
	g.store()
	g.show_found("מתנה מ%s"%DB.SIS[who],[[q[2],q[0],Color(DB.TINT[who]),1]],func():
		g.toast(q[1],q[2])
		g.toast("%s: %s"%[DB.SIS[who],q[4]],"res://art/paper/face_%d.png"%who)
		if then.is_valid():then.call())
static func talk(g,who:int):
	var n=mini(LINES[who].size()-1,2 if g.S.flags.has("end") else 1 if int(g.S.seals)>=6 else 0)
	g.say(LINES[who][n].duplicate())
static func populate(w,Tales):
	for who in ALL:
		if not met(w.g,who) or KEEP[who][3][0]!=w.id:continue
		if Tales.busy_with(w.g,who):continue          # out, waiting where the next story begins
		var a=Tales.teller(w,who,Vector2(KEEP[who][3][1],KEEP[who][3][2]))
		w.spots.append({"p":a.position+Vector2(0,30),"r":96,"kind":"tale","role":"friend","n":who,"who":a,"text":"לדבר עם "+DB.SIS[who]})
