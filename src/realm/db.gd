extends RefCounted
## Everything the kingdom knows: sisters, powers, gear, goods, creatures, errands and story.
const A="res://art/realm/"
# Heroes 0-2 are the sisters. 3-6 are friends met on the way: each fights in the style of one of the sisters.
const More=preload("res://src/realm/friends.gd")         # heroes 7-12 and what came with them
const Chain=preload("res://src/realm/chain_book.gd")     # creatures 68-77 and keepers 14-18
const HEROES=3                                         # only the sisters walk and fight
const PEOPLE=13                                        # everybody who has a face and a name, 0-12
const STYLE=[0,1,2,1,0,0,0]+More.STYLE                 # 0 casts, 1 runs in, 2 shoots
const MALE=[false,false,false,true,false,true,false]+More.MALE
const FINISH=["light","shadow","nature","wind","fire","ice","rose"]+More.FINISH
const SIS=["אביגיל","ארבל","אביה","איתן","שלהבת","שלגון","הילה"]+More.NAME
const JOB=["קוסמת הכוכבים","צללית הוורדים","קשתית היער","אביר השבועה","קוסמת האש","קוסם הקרח","כוהנת השיר"]+More.JOB
const TINT=["#6fb8ff","#ff7fb8","#8fe07a","#7f97ea","#ff8a4c","#7fcdf0","#5fcdb4"]+More.TINT
const TIER=[0,7,2,5,6,3,4,1,8,9]            # order in which the ten outfits appear
const SET_NAME=["כוכב הספיר","כנף האש","נצר היער","סהר הלילה","שלג הפסגות","שמש המדבר","פנינת הים","פריחת השקד","לב הדרקון","שחר הרקיע"]
## What a whole outfit of six gives on top of its ten percent.
const SET_PERK=[{"mpregen":3},{"atk":12},{"luck":.12},{"crit":.05},{"def":12},{"coins":.2},{"mpregen":5},{"hpregen":.03},{"atk":26},{"dodge":.08}]
const SET_WORDS=["3 מאנה בכל תור","כוח +12","12% יותר שלל","פגיעה מדויקת +5%","הגנה +12","20% יותר מטבעות","5 מאנה בכל תור","3% חיים בכל תור","כוח +26","8% התחמקות"]
const SLOT_NAME=["כתר","בגד","מכנסיים","כפפות","מגפיים","נשק"]
const WEAPON=["מטה","פגיונות","קשת","חרב","שרביט להבה","שרביט כפור","מטה השיר"]+More.WEAPON
const RARITY=["#cfd8ea","#cfd8ea","#8fe07a","#8fe07a","#6fb8ff","#6fb8ff","#c79bff","#c79bff","#ffb54a","#ff8a5c"]
const RARITY_NAME=["פשוט","פשוט","מיוחד","מיוחד","נדיר","נדיר","אגדי","אגדי","מלכותי","שמימי"]
const REGION=["grove","garden","desert","coast","lanterns","peaks","ember","mines","temple"]
const REGION_NAME={"meadow":"שדה השקדיות","village":"כפר השקד","grove":"חורש הרימונים","garden":"גן הנחשים","desert":"מדבר השמש","coast":"חוף האלמוגים","lanterns":"יער הפנסים","peaks":"פסגות השלג","ember":"הר הגחלת","mines":"מכרות הדרקון","temple":"היכל הזמן"}
const PIN={"meadow":[505,300],"village":[620,400],"grove":[850,410],"garden":[1030,340],"desert":[350,390],"coast":[620,560],"lanterns":[640,240],"peaks":[540,110],"ember":[840,130],"mines":[1010,200],"temple":[1150,70]}
const MAX_UP=5
const DIFFICULTY=["סיפור","הרפתקה","אתגר","אגדה"]
const RULES=["פגיעות חלשות יותר וחלון תזמון רחב","הקושי עולה בהדרגה. מהמדבר כדאי להתכונן למתקפה טעונה","שומרים מסוכנים יותר וחלון תזמון קצר. חולשה והגנה חשובות במיוחד","לכל יצור יש תוכנית. 25% יותר ניסיון ומטבעות למי שמעז"]
# Two tempering stars count like a newer set against a keeper's armour.
static func weapon_grade(weapon:Array)->int:
	return tier_of(int(weapon[0]))+int(weapon[1])/2
static func armour(tier:int,weapon:Array)->int:
	if tier<3:return 0
	return 12*clampi(tier-weapon_grade(weapon),0,3)
# Scale from the region, never from the party or their inventory.
static func pressure(tier:float,boss:bool,level:int)->Vector2:
	if level==0:return Vector2.ONE
	var late=clampf((floorf(tier)-1.0)/7.0,0,1)
	var hard=1.0 if level>=2 else 0.0
	var hp=1.0+late*(.14 if boss else .12)+hard*.12
	var attack=1.0+late*(.32 if boss else .16)+hard*(.13+.06*late)
	if not boss:                              # packs along the way should ask for some thought, once the first grove is behind
		var way=clampf(tier/1.5,0,1)
		var far=clampf((tier-1.5)/2.0,0,1)     # by now the sisters have powers that reach a whole pack at once
		hp*=1.0+.10*way+.45*far
		attack*=1.0+.17*way+.20*far
	if level==3:
		hp*=1.14
		attack*=1.12
	return Vector2(hp,attack)
## A pack is measured against how many stand before it: [life, strength].
const CROWD=[[1.0,1.0],[.40,.52],[.72,.84],[1.0,1.0],[1.22,1.15]]
## A hero as she is before the journey begins.
static func hero(i:int)->Dictionary:
	var sk={}
	sk["0"]=1
	return {"lv":1,"xp":0,"hp":1,"mp":1,"pts":0,"sk":sk,"use":{},"eq":[[-1,0],[-1,0],[-1,0],[-1,0],[-1,0],[0,0]],"acc":{"ring":"","neck":"","ear":"","charm":"","gem":""}}
## The word that fits the one it is said about.
static func word(who:int,she:String,he:String)->String:return he if MALE[who] else she
## Friends change clothes three times on the way: which of their pictures fits the armour they wear.
static func look(h:Dictionary)->int:
	var t=tier_of(int(h.eq[1][0])) if int(h.eq[1][0])>=0 else 0
	return 0 if t<4 else 1 if t<7 else 2
static func friend(i:int,h:Dictionary)->String:return "friend/%d_%d.webp"%[i,look(h)]
static func tier_of(s:int)->int:return TIER.find(s)
## Hidden places: [difficulty, where the battle is painted, the map its entrance is on, where, what the entrance looks like]
const Guests=preload("res://src/realm/guests_book.gd")
static var DEN:Dictionary=DENS.merged(Guests.HOUSE)
const DENS={"meadow":[0,"grove","village",[430,390],"gateopen"],"abbey":[1,"lair_garden","garden",[1850,1070],"cave"],"citadel":[2,"lair_desert","desert",[2590,870],"down"],"kiln":[4,"lair_ember","lanterns",[1750,1170],"cave"],"grotto":[5,"lair_peaks","peaks",[2630,770],"cave"],
"castle":[5,"lanterns","lanterns",[2830,1130],"gateopen"],"castlehall":[5,"temple","",[0,0],""],"castlesew":[5,"temple","",[0,0],""],"castlenursery":[5,"temple","",[0,0],""],"castletower":[5,"lair_lanterns","",[0,0],""]}
static func place_tier(map:String)->int:return DEN[map][0] if DEN.has(map) else maxi(0,REGION.find(map.trim_prefix("lair_")))
static func arena(map:String)->String:return DEN[map][1] if DEN.has(map) else map

# ------------------------------------------------------------------ powers
# [name, words, kind, mana, strength, target, effects, staging, element]
const EL_NAME={"light":"אור","ice":"כפור","shadow":"צל","rose":"ורד","nature":"יער","wind":"רוח","fire":"אש"}
const EL_TINT={"light":"#ffd873","ice":"#8fdcff","shadow":"#b58cff","rose":"#ff86bd","nature":"#9be57c","wind":"#b9f0d8","fire":"#ff8a4c"}
const SKILL=[[
 ["חוט אור","כדור אור קטן עף אל היצור.","hit",5,1.3,"one",{},"shot","light"],
 ["מגן כוכב","מגן כוכבים סופג פגיעות מאחות אחת.","aid",8,.34,"ally",{"shield":1},"aura","light"],
 ["חותם קסום","חותם שמחליש את היצור לשלושה תורות.","hit",9,.95,"one",{"weak":3},"at","ice"],
 ["קרן אור","קרן זוהרת וחזקה.","hit",13,2.0,"one",{},"beam","light"],
 ["מסלול כוכבים","כוכבים מקיפים את אביגיל ומחזקים את הקסם.","aid",10,0,"self",{"might":4},"aura","light"],
 ["קשר חלום","היצור נרדם ומפסיד תור.","hit",13,.7,"one",{"sleep":1},"at","shadow"],
 ["שביט קרח","שביט קפוא שמאט את היצור.","hit",11,1.55,"one",{"slow":3},"shot","ice"],
 ["מגן אחיות","כיפת כוכבים מגינה על שלוש האחיות.","aid",20,.26,"party",{"shield":1},"dome","light"],
 ["שער ניצוצות","שער שמחזיר מאנה לאחיות ומזרז אותן.","aid",8,16,"party",{"mana":1,"haste":2},"dome","ice"],
 ["גשם ירח","גשם ירח פוגע בכולם וגם מרפא את האחיות.","hit",22,1.15,"all",{"bless":.14},"rain","light"],
 ["פרץ כוכב","כוכב ענק מתפרץ מעל כל היצורים.","hit",27,1.7,"all",{},"burst","light"],
 ["קבוצת כוכבים","כל כוכבי השמיים נענים לאביגיל.","hit",42,2.7,"all",{"might":3},"grand","light"],
 ["אלף לילות ולילה","כל הסיפורים שאביגיל סיפרה לפני השינה נדלקים יחד.","hit",58,3.5,"all",{"bless":.2,"weak":2},"grandburst","light"]],[
 ["להבים תאומים","שתי חתיכות מהירות.","hit",4,.72,"one",{"hits":2},"dash","rose"],
 ["זינוק ורוד","זינוק חד, ואחריו קל יותר להתחמק.","hit",7,1.5,"one",{"dodge":2},"dash","rose"],
 ["הסוואת צל","ארבל נעלמת, והמכה הבאה מכריעה.","aid",8,0,"self",{"veil":2},"aura","shadow"],
 ["סיבוב סהר","סיבוב להבים סביב כל היצורים.","hit",11,1.1,"all",{},"spin","rose"],
 ["הבזק כפול","שתי מכות כל כך מהירות שהתור הבא מגיע מוקדם.","hit",12,1.0,"one",{"hits":2,"haste_self":2},"dash","wind"],
 ["מכת ורד","מכה אחת מדויקת שמשאירה קוצים.","hit",13,2.05,"one",{"poison":2},"dash","rose"],
 ["ערפל סגול","ערפל שמבלבל את כל היצורים.","hit",13,.6,"all",{"weak":3,"poison":2},"burst","shadow"],
 ["צעד רוח","כל האחיות זזות מהר יותר.","aid",11,0,"party",{"haste":3},"aura","wind"],
 ["ריקוד להבים","שלושה מעברים דרך כל היצורים.","hit",21,.58,"all",{"hits":3},"spin","rose"],
 ["מערבולת ורדים","סופת עלי כותרת עם קוצים.","hit",25,1.55,"all",{"poison":3},"burst","rose"],
 ["מעבר צל","דרך הצל, עוקף כל הגנה ולוקח מטבעות.","hit",13,1.65,"one",{"pierce":1,"steal":1},"dash","shadow"],
 ["סופת סהר","הסהר כולו בידיים של ארבל.","hit",39,2.65,"all",{"crit":.35},"grandash","shadow"],
 ["שבע דלתות ורד","ארבל עוברת בכל הדלתות בבת אחת, וטורקת את כולן.","hit",54,.92,"all",{"hits":4,"crit":.25},"grandash","rose"]],[
 ["חץ ניצוץ","חץ זוהר ומהיר.","hit",4,1.28,"one",{},"shot","light"],
 ["קשת היער","היער מחזק את הקשת ומרפא לאט.","aid",9,0,"self",{"might":4,"regen":3},"aura","nature"],
 ["שלושה חצים","שלושה חצים, כל אחד ליצור אחר.","hit",10,.66,"one",{"hits":3,"scatter":1},"shot","wind"],
 ["פרח מרפא","פרח שמרפא אחות.","aid",9,.42,"ally",{"heal":1},"aura","nature"],
 ["חץ רוח","חץ שהודף את היצור ומעכב אותו.","hit",11,1.45,"one",{"delay":1},"shot","wind"],
 ["עין כוכב","מסמנת נקודת חולשה ליתר האחיות.","hit",8,.6,"one",{"mark":4},"at","light"],
 ["חץ מתפצל","חץ אחד שנעשה לרבים.","hit",15,1.05,"all",{},"shot","nature"],
 ["עלה ענבר","מנקה רעל וכישוף ומרפא לאורך זמן.","aid",11,.2,"ally",{"heal":1,"clean":1,"regen":4},"aura","nature"],
 ["מטר כוכבים","מאות חצי אור יורדים מהשמיים.","hit",25,1.65,"all",{},"rain","light"],
 ["חץ מנחה","חץ שתמיד מוצא את היעד.","hit",15,2.15,"one",{"pierce":1},"shot","nature"],
 ["מחסום עלים","קיר עלים מגן על כולן.","aid",19,.22,"party",{"shield":1,"guard":3},"dome","nature"],
 ["חץ השחר","החץ שמביא את הבוקר.","hit",41,2.75,"all",{"crit":.2},"grandshot","light"],
 ["הציור הראשון","אביה מציירת את כולם מחזיקים ידיים. מי שנח קם, וכולם חזקים יותר.","aid",50,.55,"party",{"wake":1,"heal":1,"might":4,"clean":1},"dome","nature"]],[
# ------------------------------------------------ Eitan, the knight of the oath
 ["חרב השבועה","מכה ישרה וכבדה.","hit",4,1.35,"one",{},"dash","wind"],["אני כאן","היצורים פונים אל איתן, והמגן שלו מתחזק.","aid",6,.22,"self",{"shield":1,"taunt":3,"guard":2},"aura","wind"],["קשת הלהב","החרב מצוירת כחצי ירח ופוגעת בכולם.","hit",10,1.05,"all",{},"spin","wind"],
 ["חומה","מגן אחד רחב מכסה את כל הצוות.","aid",15,.2,"party",{"shield":1,"guard":2},"dome","wind"],["מכת מגן","המגן מהמם את היצור לתור.","hit",11,1.1,"one",{"stun":1},"dash","wind"],["נדר הלב","כל הצוות מתרפא לאט ועומד יציב.","aid",14,0,"party",{"regen":3,"guard":2},"aura","light"],
 ["להב כפול","שתי מכות של פלדה.","hit",12,1.05,"one",{"hits":2},"dash","wind"],["נקודת התורפה","איתן מצביע, וכולם יודעים לאן לכוון.","hit",8,.7,"one",{"mark":4},"at","light"],["הסתערות","ריצה שאי אפשר לעצור.","hit",14,2.05,"one",{"pierce":1},"dash","wind"],
 ["זריחת האביר","אור הבוקר קופץ מהחרב על כולם.","hit",24,1.6,"all",{"weak":2},"burst","light"],["סופת להבים","איתן מסתובב בלב הסערה.","hit",26,.62,"all",{"hits":3},"spin","wind"],["השבועה האחרונה","הנדר כולו במכה אחת, והצוות מתחזק.","hit",40,2.6,"all",{"might":3},"grandash","light"],
 ["השער שלא נפל","איתן נעשה שער, והשער לא זז.","aid",46,.5,"party",{"shield":1,"guard":4,"regen":4},"dome","wind"]],[
# ------------------------------------------------ Shalhevet, the fire witch
 ["גחלת","ניצוץ קטן שמסרב לכבות.","hit",5,1.3,"one",{},"shot","fire"],["מטאור קטן","סלע בוער שמשאיר כוויה.","hit",10,1.45,"one",{"burn":3},"shot","fire"],["עמוד אש","אש ישרה כמו קרן.","hit",13,2.05,"one",{},"beam","fire"],
 ["עשן","ענן שמחליש את כולם.","hit",11,.55,"all",{"weak":3},"burst","fire"],["פיצוץ חם","הכול מתפוצץ, אבל בנימוס.","hit",19,1.4,"all",{"burn":2},"burst","fire"],["מערבולת להבה","סופה של אש סביב כולם.","hit",25,1.6,"all",{"burn":3},"burst","fire"],
 ["חותם הגחלת","סימן בוער שמחליש את ההגנה.","hit",9,.7,"one",{"mark":4,"burn":2},"at","fire"],["אח חמה","כיפה של חום מגינה על הצוות.","aid",18,.22,"party",{"shield":1},"dome","fire"],["להדליק את הלב","הצוות מתחזק ומתחמם.","aid",14,0,"party",{"might":3},"aura","fire"],
 ["ריקוד הלהבות","הלהבות רוקדות, והיצורים מסתחררים.","hit",16,.95,"all",{"slow":2},"rain","fire"],["גשם גחלים","גחלים יורדים מהשמיים.","hit",24,1.7,"all",{},"rain","fire"],["לב הר הגעש","ההר כולו מקשיב לשלהבת.","hit",42,2.8,"all",{"burn":4},"grandrain","fire"],
 ["שמש קטנה בכיס","כל החום של שלהבת ביצור אחד.","hit",56,5.4,"one",{"burn":4,"pierce":1},"beam","fire"]],[
# ------------------------------------------------ Shalgon, the ice mage
 ["כדור שלג","מתחיל כמשחק, נגמר בקור.","hit",5,1.25,"one",{"slow":1},"shot","ice"],["פתית שמירה","פתית ענק נתלה מול חבר ומגן.","aid",8,.32,"ally",{"shield":1},"aura","ice"],["נטיפים","שלושה נטיפים, שלושה יעדים.","hit",10,.62,"one",{"hits":3,"scatter":1},"shot","ice"],
 ["קרן כפור","קור בקו ישר.","hit",13,1.95,"one",{"slow":2},"beam","ice"],["שינה לבנה","שלג שקט מרדים את היצור.","hit",13,.7,"one",{"sleep":1},"at","ice"],["איגלו","בית של שלג לכל הצוות.","aid",19,.25,"party",{"shield":1},"dome","ice"],
 ["נשימה קרה","מחזיר מאנה ומצנן ראש חם.","aid",9,15,"party",{"mana":1,"clean":1},"aura","ice"],["סופת שלג","הכול לבן, והכול איטי.","hit",22,1.4,"all",{"slow":3},"burst","ice"],["הקפאה","קפוא במקום.","hit",15,1.2,"one",{"stun":1},"at","ice"],
 ["חצי הירח הקר","להב של קרח חוצה את כולם.","hit",15,1.2,"all",{},"spin","ice"],["ברד","מי שלמטה, שיחזיק מטרייה.","hit",24,1.65,"all",{},"rain","ice"],["הלילה הלבן","לילה שלם של שלג ברגע אחד.","hit",41,2.65,"all",{"slow":4},"grandburst","ice"],
 ["מילה אחת בשלג","שלגון אומר מילה, והכול קופא כדי לשמוע.","hit",54,2.5,"all",{"slow":4,"mark":3,"sleep":1},"grandburst","ice"]],[
# ------------------------------------------------ Hila, the priestess of song
 ["צליל רך","תו אחד שיודע לאן לעוף.","hit",4,1.15,"one",{},"shot","rose"],["פזמון מרפא","שיר קצר שמחזיר כוחות לחבר.","aid",8,.42,"ally",{"heal":1},"aura","rose"],["מנגינת הבוקר","כל הצוות מתרפא.","aid",19,.24,"party",{"heal":1},"aura","light"],
 ["בית שני","מנקה רעל, כוויה וכישוף מכל הצוות.","aid",12,0,"party",{"clean":1,"regen":2},"aura","rose"],["קצב","כולם זזים מהר יותר.","aid",12,0,"party",{"haste":3},"aura","wind"],["שיר ערש","היצור נרדם באמצע הכעס.","hit",12,.6,"one",{"sleep":1},"at","rose"],
 ["הד","הצליל חוזר פעמיים.","hit",10,.72,"one",{"hits":2},"shot","rose"],["מגן הצלילים","קיר של תווים סביב הצוות.","aid",19,.24,"party",{"shield":1},"dome","rose"],["מנה של אומץ","מחזיר מאנה לכולם.","aid",7,18,"party",{"mana":1},"aura","light"],
 ["אקורד","כל המיתרים בבת אחת.","hit",20,1.45,"all",{"weak":2},"burst","rose"],["לחן השמש","ריפוי גדול וכוח לחבר אחד.","aid",20,.7,"ally",{"heal":1,"might":3},"aura","light"],["המנון החברים","כולם שרים, וגם מי שמזייף.","hit",40,2.2,"all",{"bless":.3},"grandburst","light"],
 ["השיר שכולם זוכרים","מי שנח קם לשיר, וכולם זזים מהר.","aid",50,.6,"party",{"wake":1,"heal":1,"haste":4,"regen":3},"dome","rose"]]]+More.SKILL

const BRANCH=[[["כוכב",[0,3,10,11]],["מגן",[1,5,9,7]],["חותם",[6,2,4,8]]],[["להב",[0,3,5,11]],["צל",[2,6,10,8]],["רוח",[1,4,7,9]]],[["חץ",[0,2,6,11]],["יער",[3,7,10,1]],["עין",[5,4,9,8]]],
 [["להב",[0,6,8,11]],["מגן",[1,4,3,9]],["נדר",[7,2,5,10]]],[["להבה",[0,2,4,11]],["גחלת",[1,6,5,10]],["אח",[3,8,7,9]]],[["כפור",[0,3,7,11]],["שלג",[2,4,9,10]],["איגלו",[1,6,5,8]]],[["ריפוי",[1,3,2,10]],["צליל",[0,6,5,9]],["מקהלה",[4,8,7,11]]]]+More.BRANCH
const NEED_LV=[1,4,9,15]
const MAX_RANK=3
## Everyone sets out with one small power. The rest is hidden until the one before it has been practiced.
const REVEAL=4                              # how many times a power is used before the next one in its branch shows itself
const PRACTICE=[0,0,6,16]                   # how many times it is used before its second and its third rank
## The crowning power of each hero stands above the three branches: it opens once a branch is finished.
const CROWN=12
const CROWN_LV=22
const MAX_LV=50
## What a power of the highest rank can specialise in. It costs two points, and can be changed for one.
const MASTERY={"pow":["עוצמה","הכוח חזק יותר ב־25%"],"sav":["חיסכון","עולה 40% פחות מאנה"],"ech":["הד","30% סיכוי לתור נוסף מיד"]}
static func strength(who:int,k:int,rank:int)->float:return SKILL[who][k][4]*(1.0+.15*(rank-1))

# ------------------------------------------------------------------ growth
const BASE=[{"hp":[92,14],"mp":[60,6],"atk":[13.5,2.6],"def":[6,1.3],"spd":[10,.3],"crit":[.06,0]},
 {"hp":[106,16],"mp":[40,4],"atk":[14.5,2.75],"def":[7,1.45],"spd":[14,.4],"crit":[.14,0]},
 {"hp":[98,15],"mp":[46,5],"atk":[14,2.65],"def":[6.5,1.35],"spd":[12,.35],"crit":[.09,0]},
 {"hp":[128,19],"mp":[36,3.6],"atk":[14,2.62],"def":[9,1.8],"spd":[9.5,.28],"crit":[.06,0]},
 {"hp":[86,13],"mp":[58,6],"atk":[15,2.85],"def":[5.5,1.2],"spd":[11,.32],"crit":[.08,0]},
 {"hp":[92,14],"mp":[60,6],"atk":[13.8,2.62],"def":[6.5,1.35],"spd":[10.5,.32],"crit":[.07,0]},
 {"hp":[96,14.5],"mp":[66,6.5],"atk":[12.4,2.4],"def":[6.5,1.4],"spd":[11.5,.34],"crit":[.05,0]}]+More.BASE
static func xp_need(lv:int)->int:return int(38+26*lv+6.5*lv*lv)
const STAT_NAME={"hp":"חיים","mp":"מאנה","atk":"כוח","def":"הגנה","spd":"מהירות","crit":"פגיעה מדויקת"}
const STAT_TINT={"hp":"#ff7a86","mp":"#6fb8ff","atk":"#ffb54a","def":"#9fc4e8","spd":"#9be57c","crit":"#ff9fd0"}
static func gear_stats(slot:int,set_:int,up:int)->Dictionary:
	if set_<0:return {}
	var t=float(tier_of(set_))
	var m=1.0+.12*up
	match slot:
		0:return {"mp":roundf((6+6*t)*m),"atk":roundf((1+1.5*t)*m)}
		1:return {"def":roundf((2+2.2*t)*m),"hp":roundf((10+14*t)*m)}
		2:return {"def":roundf((1+1.5*t)*m),"hp":roundf((6+9*t)*m)}
		3:return {"atk":roundf((1+1.9*t)*m),"crit":snappedf((.01+.005*t)*m,.001)}
		4:return {"spd":roundf((1+.75*t)*m),"def":roundf((1+.8*t)*m)}
	return {"atk":roundf((4+6.2*t)*m)}
static func gear_price(slot:int,set_:int,up:=0)->int:
	var t=tier_of(set_)
	return int(roundf((45+62*t+7*t*t)*[1.0,1.3,1.0,.8,.8,1.6][slot]*(1+.35*up)/5)*5)
static func gear_name(who:int,slot:int,set_:int)->String:return "ללא "+SLOT_NAME[slot] if set_<0 else (WEAPON[who] if slot==5 else SLOT_NAME[slot])+" "+SET_NAME[set_]
## The newer friends wear the same pieces as one of the sisters, and have weapons of their own.
static func gear_icon(who:int,slot:int,set_:int)->String:return "" if set_<0 else A+"gear/%d_%d_%d.webp"%[who if who<7 or slot==5 else More.BODY[who-7],set_,slot]
static func upgrade_cost(set_:int,up:int)->Dictionary:
	var t=tier_of(set_)
	return {"coins":int((30+34*t)*(up+1)),"ore":1+up/2+t/3,"iron":1+up,"feathers":maxi(0,up-2) if t>=3 else 0}
# One previous region still pays in full. Old encounters stay useful for materials.
static func rewards(tier:float,seals:int,boss:bool,count:int)->Dictionary:
	var t=int(tier)
	var late=clampf((t-1)/7.0,0,1)
	var gap=0 if boss else maxi(0,seals-t-1)
	var xp_scale=(1.0-.16*late)*maxf(.35,1.0-gap*.22)
	var gold_scale=(1.0-.18*late)*maxf(.5,1.0-gap*.16)
	var s=foe_stats(tier)
	return {"xp":roundi(s.xp*(8 if boss else count)*xp_scale),"coins":s.coins*((9 if t<2 else 6) if boss else count)*gold_scale}

# ------------------------------------------------------------------ goods
# id: [name, words, kind, price, {effects}]
static var ITEM:Dictionary=GOODS.merged(More.ITEM)
const GOODS={
"b0":["שיקוי חיים","מחזיר 40% מהחיים לאחות אחת.","use",30,{"heal":.4,"flat":40}],"b1":["שיקוי מאנה","מחזיר 45% מהמאנה לאחות אחת.","use",36,{"mana":.45,"flat":15}],
"b2":["נוגדן","מנקה רעל, עייפות וכישוף.","use",22,{"clean":1}],"b3":["סם פלא","ממלא חיים ומאנה לשלוש האחיות.","use",210,{"heal":1.0,"mana":1.0,"party":1}],
"b4":["דבש","מרפא מעט בכל תור.","use",28,{"heal":.15,"regen":4}],"b5":["שיקוי תקומה","מעיר אחות שנחה ונותן לה חצי מהחיים.","use",95,{"revive":.5}],
"b12":["רימון","מתוק וחזק: חיים ומאנה.","use",24,{"heal":.18,"mana":.18}],"b13":["ענבים","מחזירים מאנה.","use",16,{"mana":.2}],"b14":["חלה","חלה חמה לשלוש האחיות.","use",58,{"heal":.35,"party":1}],
"b15":["גבינה","ממלאת את הבטן.","use",14,{"heal":.2}],"b16":["תפוח","חטיף קטן לדרך.","use",9,{"heal":.12}],"b17":["דג צלוי","ארוחה של דייגים.","use",26,{"heal":.35}],
"b22":["שעון חול","מעכב את כל היצורים בקרב.","use",80,{"delay":1}],"b23":["מנורת פלא","מחזירה את האחיות לכפר ברגע.","field",60,{"home":1}],
"b8":["מפתח כסף","פותח תיבת דרקון.","key",120,{}],"b9":["מפתח מכונף","פותח תיבת רקיע.","key",260,{}],"b18":["מפת אוצר","מראה את כל התיבות באזור.","field",70,{"reveal":1}],
"b10":["גביש סגול","סוחרים משלמים עליו יפה, ואפשר ליצור ממנו ליד המדורה.","mat",42,{}],"b11":["עפרת ספיר","הנפח צריך אותה לשדרוגים.","mat",26,{}],"b24":["עצי הסקה","בשביל התנור של האופה.","mat",8,{}],"b25":["מטיל ברזל","הנפח צריך אותו לשדרוגים.","mat",18,{}],
"b26":["גליל עור","עור חזק ונקי.","mat",16,{}],"b27":["גליל חוטים","חוט זהב דק.","mat",14,{}],"b28":["נוצת אש","לחישול מתקדם. חפשו גריפונים בחוף ודרקוני גחלת בהר.","mat",58,{}],"b29":["מרווה","ריח של גבעות אחרי גשם.","mat",10,{}],
"b30":["מגן ישן","אספנים אוהבים אותו.","mat",90,{}],"b31":["חרב טקסית","לא חדה, אבל יפה.","mat",110,{}],"b32":["גרזן גביש","כבד ונוצץ.","mat",130,{}],"b33":["עוד","המיתרים עוד מכוונים.","mat",150,{}],"b34":["נבל","נבל קטן מעץ שקד.","mat",170,{}],"b35":["ביצת דרקון","משהו זז בפנים.","mat",320,{}],
"a0":["ספר קסמים ישן","כתב יד של קוסמת.","mat",60,{}],"a4":["פגיונות אימון","קהים לגמרי.","mat",45,{}],"a8":["קשת עץ","קשת של מתחילות.","mat",45,{}],"a11":["אשפת חצים","תפורה ביד.","mat",55,{}],"a3":["גלימת כוכבים","גלימה מתערוכה.","mat",140,{}],"a7":["ברדס ארגמן","ברדס של להקת נודדים.","mat",120,{}],
# ---- cooked by the fire, pouches to throw, letters from home (src/realm/craft.gd)
"d0":["תפוחים בדבש","מתוק שנותן כוח: חיים, וגם מכות חזקות יותר.","use",55,{"heal":.35,"might":3}],"d1":["כריך גבינה חמה","ארוחה לשלוש האחיות, ועמידה יציבה.","use",85,{"heal":.25,"party":1,"guard":3}],"d2":["דג במרווה","ארוחה גדולה למי שצריכה אותה.","use",60,{"heal":.7,"regen":4}],
"d3":["תבשיל רימונים","ממלא את שלוש האחיות לאט ובאהבה.","use",90,{"heal":.32,"party":1,"regen":3}],"d4":["מיץ ענבים חגיגי","מאנה לשלוש האחיות.","use",75,{"mana":.4,"party":1}],"d5":["עוגת הכוכב","סוכר! כולם זזים מהר יותר.","use",90,{"heal":.15,"party":1,"haste":4}],
"d6":["סעודת כל הטעמים","מרפאת, מחזירה מאנה ומחזקת את כולם.","use",280,{"heal":.6,"mana":.4,"party":1,"might":3}],"d7":["חלת הבית","הריח שלה מעיר את כל מי שנחים.","use",190,{"revive":.5,"heal":.3,"party":1}],
"d10":["שקיק אש","זורקים אותו אל היצורים: אש וכוויה לכולם.","use",95,{"boom":"fire","pw":1.7,"trick":"burn"}],"d11":["שקיק כפור","קור ואיטיות לכל היצורים.","use",85,{"boom":"ice","pw":1.5,"trick":"slow"}],"d12":["שקיק אור","הבזק שמחליש את כל היצורים.","use",85,{"boom":"light","pw":1.5,"trick":"weak"}],"d13":["שקיק נבגים","ענן ירוק ורעיל. לא להריח.","use",60,{"boom":"nature","pw":1.2,"trick":"poison"}],
"d14":["מגן נייר","מתקפל לפני כל אחות וסופג פגיעות.","use",80,{"party":1,"shield":.3}],"d15":["מכתב מהבית","מנקה כל כישוף ומחזיר חיים ומאנה לכולם.","use",130,{"party":1,"heal":.25,"mana":.25,"clean":1}],
"d60":["בד תפור","טלאי קטן, חזק מאוד.","mat",48,{}],"d75":["שקיק סיכות","סיכות ורוח: פוגע בכולם ומסמן אותם.","use",120,{"boom":"wind","pw":2.1,"trick":"mark"}],"d76":["מרק כפתורים","לא אוכלים את הכפתורים. מרפא, מחזק ומייצב את שלוש האחיות.","use",210,{"heal":.5,"party":1,"might":3,"guard":3}],
"d50":["נייר לבן","דף שעוד לא יודע מה הוא יהיה.","mat",40,{}],
# ---- stones for the weapon: el changes the element of a simple blow, the rest is in fight.gd (stone)
"d20":["אבן אש","מכה רגילה באש, ולפעמים כוויה. כוח +8","gem",980,{"el":"fire","trick":"burn","atk":8}],"d21":["אבן כפור","מכה רגילה בכפור, ולפעמים איטיות. הגנה +8","gem",860,{"el":"ice","trick":"slow","def":8}],"d22":["אבן אור","מכה רגילה באור. פגיעה מדויקת +6%","gem",620,{"el":"light","crit":.06}],"d23":["אבן צל","מכה רגילה בצל, ולפעמים חולשה. כוח +6","gem",840,{"el":"shadow","trick":"weak","atk":6}],
"d24":["אבן יער","מכה רגילה ביער, ולפעמים רעל. חיים +40","gem",580,{"el":"nature","trick":"poison","hp":40}],"d25":["אבן רוח","מכה רגילה ברוח. מהירות +4","gem",760,{"el":"wind","spd":4}],"d26":["אבן ורד","מכה רגילה בוורד, וחלק מהפגיעה חוזר כחיים.","gem",700,{"el":"rose","leech":.18}],
"d30":["לב הכוכב","מכה רגילה של אביגיל מתפזרת לכל היצורים. 6 מאנה בכל תור.","gem",2400,{"who":0,"el":"light","splash":.5,"mpregen":6}],"d31":["לב הוורד","אחרי מכה רגילה, ארבל לפעמים משחקת מיד שוב. כוח +20","gem",2400,{"who":1,"el":"rose","again":.35,"atk":20}],"d32":["לב העלה","חץ רגיל של אביה עובר כל הגנה. פגיעה מדויקת +12%","gem",2400,{"who":2,"el":"nature","pierce":1,"crit":.12}],
"d33":["לב השבועה","כל קרב נפתח במגן על שלוש האחיות. הגנה +20","gem",2400,{"el":"wind","open":"shield","def":20}],"d34":["לב הגחלת","כל מכה רגילה מדליקה. כוח +24","gem",2400,{"el":"fire","trick":"burn","sure":1,"atk":24}],"d35":["לב הכפור","כשהקרב מתחיל, כל היצורים כבר קרים ואיטיים. מאנה +60","gem",2400,{"el":"ice","open":"slow","mp":60}],"d36":["לב השיר","כל קרב נפתח בשיר שמרפא את כולן. ריפוי +20%","gem",2400,{"el":"rose","open":"regen","healing":.2}],
"d74":["חוט הזהב","מכה רגילה באור, ולפעמים מיד עוד אחת. כוח +26","gem",2800,{"el":"light","again":.22,"atk":26}],
"d40":["טבעת הקשת","כל הצבעים ביחד. כל התכונות +6%","ring",2000,{"allup":.06}],"d41":["מדליית דודידו","25% יותר מטבעות ו־10% יותר שלל. וגאווה.","neck",900,{"coins":.25,"luck":.1}],"d42":["עגילי גחלילית","3 מאנה בכל תור, פגיעה מדויקת +3%","ear",620,{"mpregen":3,"crit":.03}],"d43":["לילה מנייר","8% התחמקות, 2% חיים בכל תור","charm",900,{"dodge":.08,"hpregen":.02}],"d70":["סימנייה אדומה","קשורה רק מצד אחד. כל התכונות +4%, והקשר מתמלא הרבה יותר מהר.","charm",3000,{"allup":.04,"bond":.5}],"d71":["אצבעון זהב","הגנה +28, חסימה מצליחה סופגת יותר.","ring",2200,{"def":28,"block":.15}],"d72":["מספרי הרוח","כוח +24, פגיעה מדויקת +5%","neck",2300,{"atk":24,"crit":.05}],"d73":["עגילי כפתור","חיים +170, 3% חיים בכל תור","ear",2000,{"hp":170,"hpregen":.03}],"d44":["העיפרון של אביה","כל התכונות +5%, והקשר מתמלא מהר יותר.","charm",2600,{"allup":.05,"bond":.25}],
"a13":["טבעת ורד","כוח +5","ring",140,{"atk":5}],"c0":["טבעת ספיר","מאנה +18","ring",150,{"mp":18}],"c1":["טבעת להבה","כוח +10","ring",420,{"atk":10}],"c2":["טבעת שריג","חיים +55","ring",300,{"hp":55}],"c3":["טבעת סהר","פגיעה מדויקת +7%","ring",520,{"crit":.07}],"c4":["טבעת כפור","הגנה +12","ring",560,{"def":12}],
"a12":["תליון ירח","מאנה +12","neck",120,{"mp":12}],"a15":["תליון כוכב","כוח +4, חיים +20","neck",170,{"atk":4,"hp":20}],"c5":["שרשרת שמש","ריפוי חזק יותר ב־20%","neck",380,{"healing":.2}],"c6":["שרשרת הים","5 מאנה בכל תור","neck",460,{"mpregen":5}],"c7":["שרשרת השקד","4% חיים בכל תור","neck",480,{"hpregen":.04}],"c8":["שרשרת הדרקון","כוח +18","neck",900,{"atk":18}],"c9":["שרשרת השחר","כל התכונות +8%","neck",1500,{"allup":.08}],
"c10":["עגילי רימון","20% יותר מטבעות","ear",260,{"coins":.2}],"c11":["עגילי עלים","הגנה +7","ear",240,{"def":7}],"c12":["עגילי כוכב","כוח +8","ear",360,{"atk":8}],"c13":["עגילי ירח","פגיעה מדויקת +5%","ear",400,{"crit":.05}],"c14":["עגילי ים","מהירות +3","ear",340,{"spd":3}],
"a14":["מגפי מסע","הולכים מהר יותר בשדה.","charm",180,{"walk":.15}],"c15":["חמסה","חסימה מצליחה סופגת יותר.","charm",300,{"block":.2}],"c16":["נבל זהב","קשר האחיות מתמלא מהר יותר.","charm",440,{"bond":.35}],"c17":["סיכת נוצה","מהירות +4","charm",480,{"spd":4}],"c18":["מצפן עתיק","15% יותר שלל","charm",420,{"luck":.15}],"c19":["סיכת פרפר","10% התחמקות","charm",620,{"dodge":.1}],
"c20":["ספר הכוכבים","נקודת כוח לכל אחות.","field",600,{"point":1}],"c21":["ספר האש","נקודת כוח לכל אחות.","field",600,{"point":1}],"c22":["ספר הטבע","נקודת כוח לכל אחות.","field",600,{"point":1}],"c23":["ספר הסהר","נקודת כוח לכל אחות.","field",600,{"point":1}],"c24":["ספר הכפור","נקודת כוח לכל אחות.","field",600,{"point":1}]}
const KIND_NAME={"use":"שיקויים ואוכל","field":"חפצי מסע","key":"מפתחות","mat":"סחורה וחומרים","ring":"טבעת","neck":"שרשרת","ear":"עגילים","charm":"קמע","gem":"אבן נשק"}
const ACC=["ring","neck","ear","charm","gem"]
## Whether something can be worn by this one: the seven heart stones know their owner.
static func fits(id:String,who:int)->bool:return int(ITEM[id][4].get("who",who))==who
## Things that only make sense while fighting.
static func battle_only(id:String)->bool:
	var e=ITEM[id][4]
	return e.has("delay") or e.has("boom") or e.has("shield")
## What a shop pays. Things made by hand sell for less than what went into them.
static func sell_price(id:String)->int:return maxi(1,int(ITEM[id][3]*(.6 if ITEM[id][2]=="mat" else .2 if id[0] in ["d","e"] else .4)))
static func item_icon(id:String)->String:return A+"loot/"+id+".webp"
static func item_tint(id:String)->Color:
	var p=ITEM[id][3]
	return Color("#cfd8ea" if p<60 else "#8fe07a" if p<200 else "#6fb8ff" if p<450 else "#c79bff" if p<850 else "#ffb54a")
# shops: [title, greeting, kinds of wares, who pays for what]
static var SHOP:Dictionary=stock(WARES)
static func stock(from:Dictionary)->Dictionary:
	var out=from.duplicate(true)
	for k in More.SHOP:out[k][2]=out[k][2]+More.SHOP[k]
	return out
const WARES={
"food":["מאפיית החלות","ריח של חלה? זה התנור שלי. קחו משהו לדרך!",["b16","b15","b14","b4","b13","b12"],1],
"potion":["בית המרקחת","כל שיקוי כאן מבושל לאט ובאהבה.",["b0","b1","b2","b4","b5","b22","b3","b29","d13","d12"],12],
"smith":["נפחיית הגחלת","כל שני כוכבי חישול בנשק עוזרים לחדור עוד שכבה בשריון השומרים.",[],2],
"market":["אוהל השוק","הכול מוצע כאן, והכול נקנה כאן!",["b8","b9","b18","b23","b25","b11","b26","b27","a14","c18"],9],
"jewel":["צורפת אבני החן","לכל אבן יש אופי. איזו מהן קוראת לכן?",["a13","c0","c2","c1","c3","c4","a12","a15","c5","c6","c7","c8","c10","c11","c12","c13","c14","c15","c16","c17","c19","c9","d24","d22","d26","d25","d23","d21","d20"],5],
"fish":["דוכן הדייג","הדג של הבוקר, המרק של הערב.",["b17","b0","b1","b22"],8],
"mine":["עגלת הכורה","אבנים נוצצות, מחיר ישר.",["b11","b25","b10","b0","b1","b5","b8","d11","d10"],10]}

# ------------------------------------------------------------------ creatures
# [name, weak, resists, strike sheet, strike words, trick, drops, how it moves]
const FOE=[
["מלך הריר","ice","rose",0,"התזת ריר","slow",["b29","b4"],"hop"],["פטריון","fire","nature",2,"ענן נבגים","poison",["b29","b24"],"hop"],["צברון","rose","nature",10,"פרץ קוצים","poison",["b27","b16"],"hop"],
["גולם היער","shadow","rose",1,"מחץ אדמה","stun",["b25","b24"],"stomp"],["דרקון גחלת","ice","light",3,"נשיפת גחלת","burn",["b28","b10"],"fly"],["עטלף סהר","light","shadow",6,"ציפורני סהר","weak",["b26","b27"],"fly"],
["גריפון תכלת","shadow","wind",4,"צלילת ברק","stun",["b26","b28"],"fly"],["איל ענן","rose","wind",4,"נגיחת רעם","",["b27","b15"],"hop"],["ספר רעב","fire","light",9,"מילים לוחשות","sleep",["b27","a0"],"fly"],
["רוח הפנס","light","rose",9,"לחישת פנס","weak",["b10","b13"],"fly"],["חרפושית ספיר","nature","ice",1,"קרן ספיר","",["b11","b10"],"stomp"],["נחש מכונף","wind","nature",2,"ארס מתוק","poison",["b26","b2"],"fly"],
["שועל ירח","nature","light",9,"זינוק ירח","sleep",["b26","b10"],"hop"],["אייל אזמרגד","shadow","nature",10,"קרני יער","",["b26","b12"],"hop"],["צב הלבה","ice","rose",3,"פרץ לבה","burn",["b25","b11"],"stomp"],["אריה השחר","shadow","light",6,"שאגת שחר","stun",["b28","b10"],"stomp"],
# The second family (tools/realm/variants.py). The ninth field is what it does for its pack:
# mend heals the weakest, ward shields everyone, twin strikes two sisters, rage grows stronger when hurt.
["ריר תות","wind","rose",5,"התזה דביקה","slow",["b16","b4"],"hop","mend"],["פטריון לילה","light","shadow",6,"נבגי חלום","sleep",["b29","b27"],"hop","ward"],["צברון כפור","fire","ice",7,"מחטי קרח","slow",["b27","b11"],"hop","twin"],
["גולם השונית","wind","ice",5,"גל אבן","stun",["b25","b11"],"stomp","ward"],["דרקון טל","ice","nature",2,"נשיפת טל","weak",["b28","b29"],"fly","mend"],["עטלף שקיעה","ice","rose",3,"כנפי גחלת","burn",["b26","b27"],"fly","twin"],
["גריפון שקיעה","shadow","light",4,"צלילת ארגמן","mark",["b26","b28"],"fly","rage"],["איל סערה","nature","wind",4,"קול הרעם","stun",["b27","b25"],"hop","rage"],["ספר לחשים","fire","nature",9,"פסוק מהפנט","sleep",["b27","a0"],"fly","ward"],
["רוח הגאות","nature","ice",5,"לחישת ים","weak",["b10","b11"],"fly","mend"],["חרפושית אודם","ice","rose",1,"קרן אודם","mark",["b11","b10"],"stomp","rage"],["נחש הגלים","wind","ice",5,"סליל מים","slow",["b26","b29"],"fly","twin"],
["שועל אש","ice","light",3,"זינוק להבה","burn",["b26","b28"],"hop","twin"],["אייל כסף","fire","ice",7,"קרני כפור","slow",["b26","b10"],"hop","mend"],["צב הטחב","fire","nature",10,"נשימת יער","poison",["b24","b29"],"stomp","ward"],["אריה הליל","light","shadow",6,"שאגת חצות","sleep",["b28","b10"],"stomp","rage"],
# The third family (tools/paper/heroes.py).
["ריר דבש","fire","nature",11,"התזת דבש","slow",["b4","b29"],"hop","mend"],["פטריון אביב","fire","nature",2,"ענן ניצנים","poison",["b29","b24"],"hop","ward"],["צברון יבש","ice","fire",1,"קוצי שמש","mark",["b27","b16"],"hop","twin"],
["גולם אמתיסט","wind","shadow",9,"קינת הסלע","stun",["b10","b25"],"stomp","ward"],["דרקון סגול","ice","fire",3,"להבה סגולה","burn",["b28","b10"],"fly","rage"],["עטלף ים","fire","ice",5,"צרחת גלים","weak",["b26","b11"],"fly","twin"],
["גריפון יער","fire","nature",4,"צלילה ירוקה","mark",["b26","b28"],"fly","twin"],["איל ענבל","shadow","rose",9,"פעיית שינה","sleep",["b27","b15"],"hop","mend"],["ספר ימים","fire","ice",9,"פרק ארוך מאוד","sleep",["b27","a0"],"fly","ward"],
["רוח ורודה","light","rose",9,"אנחת ורדים","weak",["b10","b13"],"fly","mend"],["חרפושית ברקת","fire","nature",1,"קרן ירוקה","slow",["b11","b10"],"stomp","ward"],["נחש דבש","ice","light",11,"מבט זהב","sleep",["b26","b4"],"fly","twin"],
["שועל אלמוג","rose","ice",5,"זינוק גל","slow",["b26","b11"],"hop","mend"],["אייל אדמה","ice","nature",1,"רקיעה","stun",["b26","b24"],"hop","rage"],["צב קרחון","fire","ice",7,"נשיפת קרחון","slow",["b25","b11"],"stomp","ward"],["אריה ארגמן","ice","fire",3,"שאגת גחלים","burn",["b28","b10"],"stomp","rage"],
	# The fourth family (tools/paper/book_two.py): rubbed out down to the pencil. They come after the end of the first book.
	["ריר שקוף","shadow","ice",8,"התזת גרפיט","slow",["d50","b4"],"hop","mend"],["פטריון בלי נקודות","fire","nature",8,"ענן נסורת","weak",["d50","b29"],"hop","ward"],["קקטוס מתאר","rose","nature",8,"קו חד","mark",["d50","b27"],"hop","twin"],
	["גולם הקווים","wind","rose",8,"שרטוט כבד","stun",["d50","b25"],"stomp","ward"],["דרקון עיפרון","ice","fire",8,"נשיפת עשן","burn",["d50","b28"],"fly","rage"],["עטלף המתאר","light","shadow",8,"צליל בלי הד","sleep",["d50","b26"],"fly","twin"],
	["גריפון גרפיט","nature","wind",8,"צלילת עיפרון","mark",["d50","b28"],"fly","rage"],["איל מחוק","fire","light",8,"נגיחה עיוורת","weak",["d50","b27"],"hop","mend"],["ספר ריק","rose","light",8,"עמוד בלי מילים","sleep",["d50","a0"],"fly","ward"],
	["הדף הלבן","rose","ice",8,"מחיקה","weak",["d50"],"fly","rage"],
	# The fifth family (tools/paper/book_three.py): sewn together from scraps. They come with the third book.
	["חרפושית הכפתורים","fire","nature",1,"כפתור עף","mark",["d60","b11"],"stomp","ward"],["הנחש המסורג","fire","ice",11,"לולאה הפוכה","slow",["d60","b27"],"fly","twin"],["שועל הצמר","ice","wind",9,"זינוק רך","sleep",["d60","b26"],"hop","twin"],["אייל התחרה","fire","light",10,"קרני סיכות","mark",["d60","b27"],"hop","mend"],
	["הצב עם הכרית","wind","ice",3,"מכת כרית","sleep",["d60","b25"],"stomp","ward"],["אריה הפומפונים","shadow","rose",6,"שאגה עטופה","weak",["d60","b28"],"stomp","rage"],["ריר הטלאים","light","shadow",5,"התזת חוטים","slow",["d60","b4"],"hop","mend"],["פטריון התפרים","ice","rose",2,"ענן אבק בד","poison",["d60","b29"],"hop","ward"],
	["קקטוס כרית הסיכות","rose","fire",1,"מטר סיכות","mark",["d60","b25"],"hop","twin"],["הגולם של השמיכות","nature","shadow",10,"נפילת ערמה","stun",["d60","b10"],"stomp","rage"]]+Chain.FOE
# more packs in the open, on top of the ones in data/maps: [creature, x, y, how many]
const MORE={
"grove":[[16,1170,610,2],[30,1550,1690,1],[13,2050,930,1],[16,690,1210,2]],"garden":[[20,1570,1290,2],[27,1190,370,2],[30,1170,1830,2],[16,2790,1610,2]],
"desert":[[22,2010,2190,2],[26,650,2190,2],[21,230,1510,2],[22,1410,1710,1]],"coast":[[25,2310,650,2],[27,1970,370,2],[19,2630,450,1],[25,2050,1230,2]],
"lanterns":[[17,1610,390,2],[24,630,1350,2],[21,150,2310,2],[17,2270,1110,2]],"peaks":[[18,350,250,2],[29,2490,250,2],[23,610,2190,2],[18,930,250,2]],
"ember":[[28,630,250,2],[21,2930,890,2],[26,510,1410,2],[28,2870,270,2]],"mines":[[26,2430,1850,2],[19,310,1690,2],[21,1250,930,2],[24,1870,1530,1]],
"temple":[[31,2430,970,1],[24,570,970,2],[22,2610,1190,2],[17,390,1190,2]]}
const MORE3={
"grove":[[32,2470,1110,1],[33,290,1670,2],[16,1570,1010,2],[45,1970,1590,2]],
"garden":[[33,1370,1610,1],[43,2210,1230,2],[39,770,1470,2],[32,810,670,2]],
"desert":[[34,1870,1090,1],[42,1190,270,2],[47,2230,1550,2],[34,1670,1570,2]],
"coast":[[37,370,1030,1],[44,1370,630,2],[46,2750,1010,2],[41,1370,1070,2]],
"lanterns":[[41,1170,1190,1],[35,2010,590,2],[36,2190,1890,2],[39,1270,1550,2]],
"peaks":[[46,970,1890,1],[44,510,1670,2],[37,950,1410,2],[45,1350,730,2]],
"ember":[[47,1610,1470,1],[36,990,950,2],[34,2770,1570,2],[42,290,2190,2]],
"mines":[[35,2530,770,1],[42,2350,1650,2],[36,1670,930,2],[40,2550,990,2]],
"temple":[[40,1250,2030,1],[43,1750,2150,2],[38,1710,690,2],[47,1290,690,2]]}
## Pencil creatures, once the first book is over.
const MORE4={
"grove":[[49,990,2030,2],[48,470,870,2],[50,2830,1970,2]],"garden":[[50,2870,670,2],[49,790,1330,2],[53,2750,1970,2]],"desert":[[51,2430,510,2],[50,370,2030,2],[52,2370,1250,1]],
"coast":[[48,730,1070,2],[51,2070,1350,2],[54,2270,1990,1]],"lanterns":[[53,850,350,2],[52,1570,1990,2],[56,410,2090,1]],"peaks":[[55,2730,330,2],[53,1610,1870,2],[54,1090,450,1]],
"ember":[[52,810,1270,2],[55,2250,470,2],[56,2570,1790,1]],"mines":[[54,350,1890,2],[56,1770,1650,1]],"temple":[[56,1030,1530,2],[54,1590,670,1]]}
## The sewn ones, while the notebook is loose.
const MORE5={"grove":[[58,2050,250,2],[59,330,230,2],[60,1570,2190,1]],"garden":[[61,2110,2210,2],[62,1830,290,2],[63,210,2190,1]],"desert":[[64,390,270,2],[65,2890,2190,2],[66,810,730,1]],"coast":[[67,3010,650,2],[58,310,370,2],[59,2510,1450,1]],"lanterns":[[60,2990,2290,2],[61,2850,1750,2],[62,270,350,1]],"peaks":[[63,2910,2190,2],[64,1870,370,2],[65,2350,2150,1]],"ember":[[66,1310,330,2],[67,330,670,2],[58,1910,2170,1]],"mines":[[59,870,790,2],[60,1470,1810,2],[61,2310,470,1]],"temple":[[62,1550,1230,2],[63,1970,1230,2],[64,1010,1230,1]]}
# [name, weak, resists, [sheets], words of strikes, trick, title]
const BOSS=[
["שומר החולות","ice","rose",[1,4],["סופת חול","ברק המדבר"],"stun"],["מלך הינשופים","light","shadow",[6,9],["כנפי לילה","מבט מהפנט"],"sleep"],["מלכת הנחשים","wind","nature",[2,10],["ארס המלכה","סבך קוצים"],"poison"],
["אביר החיפושיות","nature","ice",[1,6],["קרן האביר","מחץ שריון"],"weak"],["עוף החול","ice","light",[8,3],["צלילת אש","נשיפת להבה"],"burn"],["לווייתן האלמוגים","nature","ice",[5,0],["גל ענק","סילון ים"],"slow"],
["מלכת הקרח","rose","ice",[7,4],["גן נטיפים","נשיקת כפור"],"slow"],["סבא רימון","ice","nature",[10,2],["שורשים ערים","מטר רימונים"],"poison"],["אריה הזמן","shadow","light",[11,6],["עצירת הזמן","שאגת הנצח"],"stun"],
# Printed on the wrong page and sewn there: the keepers of the third book, and she who sews.
["הלווייתן הטלוא","nature","ice",[5,11],["סילון כפתורים","גל של בד"],"slow"],["עוף הטלאים","ice","light",[3,8],["נוצת סיכה","סופת טלאים"],"burn"],["מלכת התפרים","fire","ice",[7,9],["תפר כפול","קשר של כפור"],"slow"],["האריה עם המפתח התפור","shadow","light",[11,6],["מהר מדי","שאגה בלי סוף"],"stun"],["הכורכת","wind","rose",[1,9],["שמונה מחטים","לתפור הכול"],"weak"]]+Chain.BOSS+[["הסערה שנשארה","nature","wind",[0,6],["ברק מתוך התקרה","מאה שנים של רעם"],"stun"]]
## What makes each keeper different. Nobody has a trait on the Story level. [name, what to do about it]
static var TRAIT:Dictionary=HABIT.merged(Chain.TRAIT)
const HABIT={"roots":["שורשים שותים","מתרפא בכל תור שבו לא נפגע מהחולשה שלו."],"brood":["קריאה לעזרה","באמצע הקרב מגיעים עוזרים. עד שהם נרגעים, רוב הפגיעות נבלמות."],"echo":["הד","אותו יסוד פעמיים ברצף פוגע הרבה פחות. כדאי לגוון."],
"tide":["גאות ושפל","בגאות קשה לפגוע בו, ובשפל הוא חשוף. שמרו את הכוח הגדול לשפל."],"lock":["שכחה","מדי פעם ננעל לכל אחד הכוח האחרון שבו השתמש."],"shell":["שריון קרח","פעמיים בקרב עולה שריון של קרח. החולשה שוברת אותו פי שניים מהר."],"rebirth":["תחייה","קם מהאפר פעם אחת. שמרו כוחות לסיבוב השני."],
"counter":["פגיעה נגדית","תקיפה בלי תזמון חוזרת אל מי שתקף."],"double":["זמן כפול","בכל תור שלישי הוא פועל פעמיים. כדאי להיות עם מגן."],"shift":["חולשה מתחלפת","החולשה משתנה כל שני תורות. עיניים על הסימן."],"thread":["חוט קושר","שניים נקשרים, ומי שנפגע מכאיב גם לשני. הגנה או פגיעה מושלמת חותכות את החוט."]}
const BOSS_TRAIT=[["echo"],["lock"],["brood"],["counter"],["rebirth"],["tide"],["shell"],["roots"],["double"],["shift"],["rebirth","brood"],["thread","shell"],["double","lock"],["shift","thread","lock","brood"]]+Chain.BOSS_TRAIT+[["tide","double"]]
static var BULK:Dictionary=HEAVY.merged(Chain.BULK)
const HEAVY={10:.74,11:.95,12:.78,13:1.45,19:.92}
static var BROOD:Dictionary=HELP.merged(Chain.BROOD)
const HELP={2:[11,11],10:[58,60],13:[64,65]}
## Now and then a pack has a captain with a golden ribbon: stronger, with a habit of its own, and worth it.
const CAPTAIN=["זריזות","עור עבה","זעם","ריפוי"]
const BOSS_OF={"grove":7,"garden":2,"desert":0,"coast":5,"lanterns":1,"peaks":6,"ember":4,"mines":3,"temple":8}
const TRICK_NAME={"poison":"רעל","burn":"כוויה","weak":"חולשה","sleep":"שינה","stun":"הלם","slow":"איטיות","mark":"סימון","might":"כוח","haste":"זריזות","shield":"מגן","regen":"ריפוי","veil":"הסוואה","guard":"הגנה","dodge":"התחמקות","taunt":"התגרות"}
const TRICK_TINT={"poison":"#9be57c","burn":"#ff9a5c","weak":"#b58cff","sleep":"#9fb4ff","stun":"#ffd873","slow":"#8fdcff","mark":"#ffcf68","might":"#ffb54a","haste":"#b9f0d8","shield":"#6fb8ff","regen":"#8fe07a","veil":"#b58cff","guard":"#9fc4e8","dodge":"#ff9fd0","taunt":"#ffb54a"}
static func foe_stats(t:float)->Dictionary:return {"hp":64+98*t+9*t*t,"atk":18+20.5*t+.5*t*t,"def":4+4.4*t,"spd":9+.9*t,"xp":int(17+17*t+4*t*t),"coins":int(13+13*t)}

# ------------------------------------------------------------------ letter stones
const LETTERS="אבגדהוזחטיכלמנסעפצקרשתךםןףץ"
const WORDS=[["אבא","atk",4,"כוח +4"],["דג","mp",12,"מאנה +12"],["בית","hp",40,"חיים +40"],["אור","atk",8,"כוח +8"],["לב","hp",60,"חיים +60"],["כוכב","mp",24,"מאנה +24"],["אחות","def",10,"הגנה +10"],["חלום","spd",3,"מהירות +3"],["שלום","def",14,"הגנה +14"],["משפחה","hp",120,"חיים +120"],["אומץ","atk",16,"כוח +16"],["צדק","crit",.05,"פגיעה מדויקת +5%"],["סוף טוב","atk",20,"כוח +20"]]

# ------------------------------------------------------------------ errands
# id:[giver, title, words, kind, what, how many, coins, gifts, seals needed, thanks]
static var QUEST:Dictionary=ERRAND.merged(Chain.QUEST)
const ERRAND={
"cat":[16,"איפה ג׳ינג׳י?","החתול שלי, ג׳ינג׳י, רדף אחרי פרפר לחורש הרימונים ולא חזר. הוא בורח ממי שרץ אליו… אם תתקרבו לאט, הוא יבוא.","pet","grove",1,80,{"b14":2,"b1":2},0,"ג׳ינג׳י! איזה מתוק אתה… תודה, בנות. הנה משהו חם לדרך."],
"slime":[6,"ריר ליד השער","רירים נדבקו לשביל בחורש. הרגיעו ארבעה מהם.","foe",0,4,70,{"b0":3},0,"השביל נקי. גאווה לכפר!"],
"shroom":[12,"נבגים לשיקוי","הפטריונים מפזרים נבגים. הרגיעו חמישה, והאוויר יתנקה.","foe",1,5,90,{"b1":3,"b2":2},0,"עכשיו אפשר לבשל בלי להתעטש."],
"wood":[1,"תנור רעב","בלי עצי הסקה אין חלות. הביאו לי ארבעה.","bring","b24",4,60,{"b14":3},0,"התנור שר! קחו חלות חמות."],
"iron":[2,"ידיים של נפח","שלושה מטילי ברזל, ואראה לכן מה זה ציוד אמיתי.","bring","b25",3,60,{"b11":3},0,"עכשיו אפשר לשדרג ברצינות."],
"oud":[11,"מנגינה אבודה","נגנתי פעם מול הנחשים. חזרו בשלום מגן הנחשים ואכתוב עליכן שיר.","seal","",2,120,{"c16":1},1,"הנה השיר, והנה נבל קטן שיזכיר לכן לשיר יחד."],
"letter":[4,"מכתב לנסיך","יש לי מכתב לנסיך הבזים במדבר. אני לא מוצא את הדרך. תמסרו לו?","meet",13,1,130,{"a15":1},2,"הוא קרא ובכה קצת. תודה."],
"cactus":[13,"צל לבז","הצברונים תפסו את נווה המדבר. הרגיעו חמישה.","foe",2,5,150,{"b22":2,"c2":1},2,"הבז חזר לשתות. אני חייב לכן."],
"sage":[7,"תה מרווה","חמש מרוות, ויהיה תה לכל הכפר.","bring","b29",5,110,{"b5":2},1,"שבו, שתו. הידיים שלכן קרות."],
"fish":[8,"רשת קרועה","שלושה גלילי חוטים, ואוכל לתקן את הרשת.","bring","b27",3,140,{"b17":4,"c14":1},3,"הים שוב נדיב."],
"bats":[15,"כנפיים בחושך","עטלפי הסהר מכבים את הפנסים. הרגיעו שישה.","foe",5,6,240,{"c13":1},4,"היער מואר. כל הכבוד, לוחמות."],
"books":[0,"ספרים שברחו","ספרים רעבים ברחו מהספרייה שלי ליער. הרגיעו ארבעה.","foe",8,4,260,{"c20":1},4,"הם חזרו למדף. כמעט כולם."],
"fox":[14,"עקבות בשלג","שועלי הירח מבולבלים מהקור. הרגיעו חמישה.","foe",12,5,320,{"c4":1},5,"הם ישנים עכשיו, כמו שצריך."],
"ore":[10,"עגלה ריקה","שש עפרות ספיר, והעגלה שלי תתגלגל שוב.","bring","b11",6,380,{"b9":1,"c1":1},6,"שמעתן? היא מתגלגלת!"],
"gems":[5,"עדי למלכה","ארבעה גבישים סגולים ליצירה הכי יפה שלי.","bring","b10",4,320,{"c12":1},3,"קחו עגילים. הם נוצצים כמוכן."],
"feather":[3,"שמיכה שלא מתקררת","שלוש נוצות אש לשמיכות של הפונדק.","bring","b28",3,420,{"c7":1},6,"הלילה אף אורח לא ירעד."],
"tart":[1,"תות או לא תות","רירי התות מתגנבים לי לקמח, והחלות יוצאות ורודות. הרגיעו שלושה.","foe",16,3,80,{"b15":1,"b16":3},0,"לבן, רך וריחני. ואת הוורודות כבר אכלו הילדים."],
"moss":[7,"טחב על הלב","מצבי הטחב מכינים משחה לברכיים. הרגיעו שניים, והם יתנו קצת מרצונם.","foe",30,2,120,{"b2":2,"b29":2},1,"זקן אחד בכפר כבר ירד במדרגות בלי לגנוח.","sage"],
"dew":[12,"טיפה אחת בבקבוק","לשיקוי הבא חסר לי טל של דרקון. הרגיעו שלושה דרקוני טל.","foe",20,3,140,{"b22":2,"b3":1},1,"טיפה אחת, וכל הבקבוק שר.","shroom"],
"dune":[13,"צל של כנפיים","הבז שלי לא עף כשגריפוני השקיעה בשמיים. הרגיעו שלושה.","foe",22,3,190,{"c2":1,"b28":1},2,"תראו אותו. הוא כתב בשמיים מעגל שלם.","cactus"],
"tide":[8,"רוחות בגאות","בלילה רוחות הגאות מושכות לי את הסירה אל העומק. הרגיעו ארבע.","foe",25,4,210,{"b17":4,"b11":2},3,"הסירה במקום, והן שרות לי בחזרה.","fish"],
"song":[11,"הבית השני","לשיר עליכן חסר בית. המפקדת ביער הפנסים מכירה את המילים. תבקשו ממנה?","meet",15,1,200,{"b10":2,"b27":2},4,"עכשיו יש לשיר התחלה, אמצע, ומקום ששרים בו ביחד.","oud"],
"lamp":[15,"פנס לכל ילד","ליד השביל ישנים ילדי היער. שלושה גבישים סגולים, ולכל אחד יהיה אור קטן.","bring","b10",3,260,{"b27":3,"b22":2},4,"אף אחד לא מפחד הלילה. גם אני לא, אבל אל תגלו.","bats"],
"spells":[0,"לחש בלי האות ל׳","ספרי הלחשים איבדו אות ומכשפים שטויות. הרגיעו ארבעה, ואחזיר להם אותה.","foe",24,4,290,{"a15":1,"b10":1},4,"ל, ל, ל! הם מזמזמים אותה כל היום. עשינו טעות.","books"],
"scarf":[14,"צעיפים לשועלים","השועלים ישנים, אבל רועדים. ארבעה גלילי חוטים, ואסרוג.","bring","b27",4,300,{"b10":2,"b3":1},5,"שועל עם צעיף. עכשיו ראיתי הכול.","fox"],
"frost":[7,"מחטים של קרח","צברוני הכפור דוקרים כל מי שיורד מההר. הרגיעו ארבעה.","foe",18,4,310,{"b22":3,"b2":2},5,"היום שלפתי אפס מחטים. יום נהדר."],
"north":[4,"המכתב הצפוני","מכתב אחרון בתיק, והוא לכוהנת הקרח. הרגליים שלי קפאו עוד לפני ההר.","meet",14,1,300,{"b18":1,"b9":1},5,"תיק ריק! אתן יודעות כמה זמן חיכיתי לתיק ריק?","letter"],
"tails":[10,"זנבות בוערים","שועלי האש מחממים לי את העגלה, אבל קצת יותר מדי. הרגיעו ארבעה.","foe",28,4,390,{"b11":3,"b28":1},6,"פושר. מושלם.","ore"],
"hammer":[2,"פטיש שזוכר","סבתא שלי חישלה עם נוצת אש. שתי נוצות, ואראה לכן מה זה חום של פעם.","bring","b28",2,360,{"b25":4,"b11":4},6,"שמעתן את הצליל הזה? זו היא. ככה בדיוק היא צחקה.","iron"],
"ruby":[5,"אבן שלא רוצה להימכר","חרפושיות האודם שומרות על אבן אחת מיוחדת. הרגיעו שלוש, ורק אסתכל. באמת.","foe",26,3,430,{"b10":3,"b11":3},7,"הסתכלתי. והיא הסתכלה בחזרה. נשארנו חברות.","gems"],
"guest":[3,"אורח בלי פנים","מישהו ישן אצלי בלילה, משלם בציור ונעלם בבוקר. תשאלו את ספרן הכוכבים אם הוא מכיר אותו.","meet",0,1,380,{"b13":3,"b3":1},7,"אם הוא חבר שלכן, החדר הקטן תמיד שלו."],
"blanket":[16,"שמיכה בגודל של צל","ג׳ינג׳י גורר כל לילה כרית אל החלון. נדמה לי שיש לו חבר חדש. שני גלילי חוטים, ואתפור שמיכה קטנה.","bring","b27",2,420,{"b14":4,"b3":1},8,"תפרתי עליה כוכב. ומאחוריו, צל. הם מחזיקים ידיים.","cat"],
"honey":[1,"דבש שמטייל לבד","הדבש שלי קם מהצנצנת והלך לחורש. הרגיעו שלושה רירי דבש, ותגידו להם שהעוגה מחכה.","foe",32,3,90,{"b4":3,"b14":1},0,"חזר, מתוק כתמיד. הוא אמר שהוא רק רצה לראות עצים.","tart"],
"lull":[11,"עדר שמפהק","אילי הענבל מפהקים כל כך יפה, שכל הגן נרדם באמצע השיר שלי. הרגיעו שלושה.","foe",39,3,130,{"b2":2,"c16":1},1,"עכשיו הקהל ער. הוא גם מבקש הדרן. אני קצת מתחרט."],
"emerald":[5,"הברקת שהלכה","הזמנתי ברקת אחת מהמדבר. הגיע מכתב: ״היא הלכה״. הרגיעו שלוש חרפושיות ברקת, ואבין לאן.","foe",42,3,180,{"b10":2,"b11":2},2,"אז היא לא הייתה אבן. היא הייתה גב. סליחה, חרפושית."],
"coral":[8,"שועלים שיודעים לשחות","שועלי האלמוג פותחים לי את הרשת ומשחררים את הדגים. הרגיעו שלושה.","foe",44,3,230,{"b17":3,"c14":1},3,"הם השאירו לי דג אחד. עם סרט. נו, אי אפשר לכעוס.","fish"],
"roses":[3,"רוח שמסדרת פרחים","רוח ורודה נכנסת לפונדק, מחליפה את הפרחים באגרטלים ונאנחת. הרגיעו שלוש, ואולי נשמע על מה.","foe",41,3,260,{"b10":2,"b3":1},4,"הן מתגעגעות למישהי שאהבה ורדים. מהיום יש באגרטל תמיד ורד אחד."],
"echo":[10,"הגולם שבוכה בהד","גולמי אמתיסט בוכים ביער, וההד מגיע עד העגלה שלי. הרגיעו שלושה.","foe",35,3,300,{"b10":3,"b25":2},4,"הם בכו כי חשבו שההד הוא מישהו שעונה. עכשיו אני עונה להם. ״שלום!״ וזה עובד."],
"turtle":[14,"צבים על השביל","צבי הקרחון נרדמו באמצע השביל, והעולים עוקפים אותם כבר שבוע. הרגיעו שלושה.","foe",46,3,340,{"c4":1,"b11":2},5,"הם זזו. עד המחר. בקצב שלהם, זו ריצה.","fox"],
"purple":[15,"סגול הוא צבע של לילה","דרקונים סגולים מסתובבים ליד הפנסים וגונבים להם את האור הכחול. הרגיעו שלושה.","foe",36,3,310,{"b28":2,"b10":2},4,"הם החזירו את הכחול ושמרו לעצמם את האדום. עסקה הוגנת.","bats"],
"diary":[0,"ימים שדולגו","ספרי הימים במקדש כתובים עד אתמול ומסרבים להמשיך. הרגיעו שלושה.","foe",40,3,520,{"c20":1,"b10":3},8,"בעמוד של היום הם כתבו: ״באו אורחות. נחמד כאן״. שלושים שנה לא קראתי משפט טוב כזה.","spells"],
# cooking, the tower and the second book
"apples":[1,"תפוחים לשולחן","החלות מוכנות, והשולחן ערום. תבשלו לי שתי מנות של תפוחים בדבש? ליד כל מקדש יש מדורה שאפשר לבשל עליה.","bring","d0",2,110,{"b14":3,"b4":2},0,"הנה, עכשיו זה שולחן. שבו רגע. לא, באמת, שבו."],
"pouch":[12,"לא להריח","אני אורזת נבגים לשקיקים, והאף שלי כבר ירוק. תכינו לי שלושה שקיקי נבגים ליד המדורה?","bring","d13",3,150,{"b2":3,"d12":2},1,"אפצ׳י! תודה. אפצ׳י! קחו גם שקיקי אור. הם רק מדגדגים.","shroom"],
"lunch":[8,"ארוחה של אחרי הדיג","כל היום דגים, ובערב אני אוכל לחם. מישהו יכין לי פעם דג במרווה? שניים, כי יש אורח.","bring","d2",2,170,{"b17":4,"a14":1},1,"האורח הוא שחף. הוא אמר שזה מצוין. אני חושב שזה מה שהוא אמר.","fish"],
"soup":[7,"סיר גדול לכפר","קר בלילות, והסיר שלי ריק. שני תבשילי רימונים, וכל הסמטה תישן טוב.","bring","d3",2,190,{"b5":2,"b3":1},2,"שמעתן? שקט. ככה נשמע כפר ששבע.","sage"],
"juice":[13,"משקה לבז ולנסיך","הבז שותה רק מיץ ענבים, ורק ביום חג. החלטתי שהיום חג. שתי כוסות.","bring","d4",2,230,{"c17":1},3,"לחיי הבז! הוא מרים כנף. זה נדיר, הוא עצלן.","cactus"],
"climb":[9,"עשר קומות של נייר","מוכר אחד במגדל הקיפולים חייב לי כסף, והוא ברח לקומה עשר. תטפסו עד אליו?","tower","",10,500,{"b9":2,"d6":1},3,"הוא שלח את הכסף ואת הנוף. את הנוף אני לא יודע איפה לשים."],
"cake":[16,"יום ההולדת של ג׳ינג׳י","ג׳ינג׳י בן חמש, או שש, הוא לא מספר. חלת הבית אחת, ונחגוג לו.","bring","d7",1,260,{"d41":1},4,"הוא ישן בתוך החלה. זאת מחמאה. קחו, הכנתי לכן מדליה. גם דודידו עזר, ולכן הוא מצויר עליה.","cat"],
"shields":[15,"מגנים לילדי היער","הילדים משחקים באבירים עם מכסים של סירים. שלושה מגני נייר, והסירים יחזרו למטבח.","bring","d14",3,310,{"d23":1},4,"יש עכשיו מלחמה גדולה ליד הפנסים. אף אחד לא נפגע, וכולם ניצחו.","bats"],
"feast":[3,"לילה מלא אורחים","כל החדרים תפוסים, והמחבת אחת. סעודה אחת של כל הטעמים, ואני אצליח לשבת לראשונה מאז האביב.","bring","d6",1,420,{"d42":1,"b3":2},5,"ישבתי. דקה שלמה. זה היה מעבר לכל מה שדמיינתי.","feather"],
"cool":[10,"עגלה לוהטת","הגלגלים מתחממים בירידה מההר. שני שקיקי כפור, ואפשר יהיה לגעת בהם בלי לרקוד.","bring","d11",2,380,{"b11":4,"d10":2},6,"קפוא ונוח. עכשיו העגלה מחליקה הצידה, אבל זו כבר בעיה אחרת.","ore"],
"sky":[9,"הנוף מלמעלה","אומרים שבקומה עשרים רואים את כל הממלכה. תעלו, ותספרו לי אם רואים את האוהל שלי.","tower","",20,900,{"c21":1,"d6":2},7,"רואים אותו! הכי צבעוני! ידעתי. אני אעלה את המחירים. לא לכן.","climb"],
"dots":[6,"שומר בלי נקודות","פטריונים בלי צבע עומדים ליד השער ולא זוכרים אם הם נכנסים או יוצאים. הרגיעו שלושה.","foe",49,3,450,{"b3":2,"d50":2},9,"הם זכרו. הם רצו לצאת. עכשיו הם רוצים להיכנס. ככה זה פטריונים.","slime"],
"whites":[0,"מדף לדפים ריקים","הדפים הלבנים שאתן מוצאות אינם ריקים. הם מחכים. הביאו לי חמישה, ואתן להם מדף.","bring","d50",5,480,{"c22":1},9,"על המדף כתבתי: ״עוד לא״. זה המדף היפה ביותר בספרייה.","books"],
"echoes":[11,"שיר בלי הד","עטלפי המתאר שומעים את השיר שלי ולא מחזירים כלום. קשה לנגן ככה. הרגיעו שלושה.","foe",53,3,470,{"d26":1,"b10":2},9,"הם החזירו לי את השיר, עם שינוי קטן בסוף. השינוי טוב יותר. אני קצת נעלב.","oud"],
"lines":[13,"קווים בחול","גולמים של קווים הולכים ליד הארמון, והחול לא יודע איפה לשבת עליהם. הרגיעו שלושה.","foe",51,3,490,{"b28":2,"d50":2},9,"החול התיישב. הבז התיישב על החול. אני התיישבתי על הבז. טעות. הוא כועס.","dune"],
"smoke":[2,"אש שאי אפשר לחשל בה","דרקוני עיפרון נושפים לי בנפחייה, ויוצא רק עשן אפור. הרגיעו שלושה, ואחזיר להם גחלת אמיתית.","foe",52,3,560,{"b28":3,"b11":4},9,"עכשיו יש לי שלושה שוליות. הם קטנים, הם נלהבים, והם שרפו את הכיסא.","hammer"],
"lost":[14,"האיל שהלך לאיבוד בשלג","אילים מחוקים עומדים בסערה, ואי אפשר לראות אותם עד שמועדים עליהם. הרגיעו שלושה.","foe",55,3,520,{"d21":1,"b3":2},9,"קשרתי לכל אחד סרט אדום. עכשיו נראה שהשלג לובש סרטים.","scarf"],
# deeds: perfect hits, captains, meals, powers brought to their peak
"beat":[11,"לנגן בזמן","קצב זה הכול. עשר פגיעות מושלמות בקרב, ואדע שיש לכן אוזן.","perfect","",10,90,{"b13":4,"b1":2},0,"שמעתי אתכן עד לכאן. טק, טק, טק. מושלם."],
"ribbon":[6,"סרטים של קפטנים","יש יצורים שמסתובבים עם סרט זהב וחושבים שהם קפטנים. הרגיעו שניים.","captain","",2,140,{"b0":3,"b25":2},1,"הקפטנים נרגעו. אחד מהם ביקש להתנדב לשמירה. אני שוקל את זה."],
"kitchen":[3,"שבוע של ארוחות","המטבח שלי שמע שאתן מבשלות ליד המדורה. חמש מנות, והוא יירגע.","cook","",5,150,{"b4":3,"b29":4},2,"המטבח נרגע. עכשיו הוא רק רוצה מתכונים.","apples"],
"deep":[2,"ללמוד עד הסוף","כוח טוב מחשלים שלוש פעמים, ואז בוחרים לו אופי. תבחרו התמחות אחת.","master","",1,260,{"b28":2,"b11":4},3,"הנה, עכשיו הוא שלכן ולא סתם כוח."],
"solo":[11,"סולו ארוך","ארבעים פגיעות מושלמות. זה כבר לא קצב, זו יצירה.","perfect","",40,340,{"d22":1,"b3":1},4,"כתבתי את זה בתווים. יצא כמעט שחור מרוב נקודות.","beat"],
"parade":[15,"מסדר קפטנים","שישה קפטנים מסתובבים ביער ומדברים אליי כאילו אני טירונית. הרגיעו אותם.","captain","",6,360,{"d25":1,"b3":1},4,"הם עמדו בשורה והצדיעו. לעץ. אבל זה התחלה.","ribbon"],
"peak":[0,"הספר שבמדף העליון","יש כוח אחד שאני מגיע אליו רק עם סולם. מי שתסיים ענף שלם תוכל ללמוד כוח שיא.","crown","",1,420,{"c20":1},5,"קראתי עליו שלושים שנה. לראות אותו זה משהו אחר."],
"admiral":[7,"הקפטנים שלא נרדמים","שנים־עשר קפטנים, וכל אחד מהם בטוח שהוא היחיד. הרגיעו אותם, ושישנו.","captain","",12,620,{"c21":1,"d6":1},7,"הם ישנים בשורה. זה הדבר הכי מסודר שראיתי.","parade"],
"patch":[16,"שמיכה לכל הכפר","מאז שהדפים זזים, קר במקומות מוזרים. שישה טלאים, ואתפור שמיכה אחת גדולה.","bring","d60",6,520,{"d76":2,"b14":4},9,"היא מכסה את הכיכר. ג׳ינג׳י כבר באמצע שלה.","blanket","tale:thread0"],
"yarn":[14,"שועלים מצמר","שועלי הצמר מתגלגלים במדרון ונעשים פקעת אחת. הרגיעו שלושה.","foe",60,3,540,{"b3":2,"d60":2},9,"הפרדתי אותם. אחד מהם יצא עם זנב נוסף. הוא מרוצה.","turtle","tale:thread0"],
"pins":[12,"כרית סיכות עם דעות","קקטוסים של סיכות עומדים אצלי בתור ומתלוננים. הרגיעו שלושה.","foe",66,3,560,{"d75":2,"b2":3},9,"הם קנו שיקוי הרגעה. בסוף הם היו לקוחות.","pouch","tale:thread0"],
"knots":[8,"הצבים של הכריות","צבים עם כריות ישנים לי בתוך הסירה. הרגיעו שלושה, לאט.","foe",62,3,560,{"b17":5,"b11":4},9,"הם עזבו. הם השאירו כרית אחת. אני לא אומר שזה רע.","coral","tale:thread0"],
"heap":[10,"ערמה בתוך המנהרה","גולמים של שמיכות חוסמים את המסילה. חמים, רכים, ולא זזים. הרגיעו שלושה.","foe",67,3,600,{"b28":2,"b10":4},9,"המסילה פנויה. נרדמתי שם פעמיים לפני שזה קרה.","echo","tale:thread0"],
"roof":[9,"הקומה שמעל השמיים","אומרים שנפתחו עוד עשר קומות. תעלו עד לארבעים, ותגידו לי אם יש שם חנות.","tower","",40,1600,{"d76":3,"c22":1},9,"אין שם חנות?! אני אורז.","sky"],
"lions":[9,"סחורה נועזת","הרגיעו ארבעה אריות שחר, ותקבלו את הדבר הכי יקר באוהל.","foe",15,4,700,{"c19":1},8,"אף סוחר לא ראה דבר כזה. הוא שלכן."]}
const GOAL=["למצוא את המערה של סבא רימון בחורש הרימונים, מזרחית לכפר.","להגיע למלכת הנחשים במקדש שבגן הנחשים, מזרחית לחורש.","לרדת לקבר השומר במדבר השמש, מערבית לכפר.","למצוא את מערת הפנינים בחוף האלמוגים, דרומית לכפר.","לעבור בשער העיר הצפוני אל מלך הינשופים ביער הפנסים.","לטפס אל ארמון הקרח שבפסגות השלג.","להגיע לקן עוף החול בהר הגחלת.","לרדת למכרות הדרקון ולמצוא את אביר החיפושיות.","להיכנס להיכל הזמן ולפגוש את אריה הזמן.","הכוכב חזר לשמיים. העולם פתוח לטיול!"]
## What a villager answers when an errand sends the sisters to them.
const MEET={"letter":[["npc/13","מכתב? בשבילי? …תגידו לשליח שהמילים הגיעו."],["2","נגיד לו."]],
"song":[["npc/15","הנגנית זוכרת? …״ואם הפנס יכבה, נחזיק ידיים בחושך.״ זה הבית השני."],["0","זה יפה. למה הפסקת לשיר?"],["npc/15","מי אמר שהפסקתי? אני שרה בשקט. שומרת."]],
"north":[["npc/14","מהמשפחה שלי בכפר. הם שואלים אם אוכל לבוא לאביב."],["2","ואת תבואי?"],["npc/14","עכשיו כן."]],
"guest":[["npc/0","משלם בציור? תראו לי. …אה. זה לא אורח. זה מי שעומד מאחורי כל כוכב במפות שלי."],["1","ואף פעם לא סימנת אותו?"],["npc/0","לא. טעות של שלושים שנה. אתקן אותה הלילה."]]}
## An errand can be taken once its seals are held and the errand it continues is finished.
static func quest_open(k:String,S:Dictionary)->bool:
	var q=QUEST[k]
	return not S.quests.has(k) and int(S.seals)>=int(q[8]) and (q.size()<12 or S.flags.has(q[11])) and (q.size()<11 or q[10]=="" or int(S.quests.get(q[10],0))==-1)
static func portrait(s:String)->String:
	if s in ["shade","nila"]:return A+"npc/shade.webp"
	if s.is_valid_int():return "" if int(s)<3 else A+"friend/%s_0.webp"%s
	if s=="lily":return "res://art/star.webp"
	if s=="dudido":return "res://art/dudu.webp"
	if s=="storm":return A+"boss/19.webp"
	if s.count("/")>1:s=s.get_base_dir()
	return A+s+".webp"
static func speaker(s:String)->String:
	if s.is_valid_int():return SIS[int(s)] if int(s)<100 else NPC[int(s)-100][0]
	if s=="lily":return "לילי"
	if s=="shade":return "הצל הקטן"
	if s=="nila":return "לילה"
	if s=="dudido":return "דודידו"
	if s=="storm":return BOSS[19][0]
	var p=s.split("/")
	if p[0]=="npc":return NPC[int(p[1])][0]
	if p.size()>2:return p[2]              # a creature that has a name of its own
	return BOSS[int(p[1])][0] if p[0]=="boss" else FOE[int(p[1])][0]
# [name, service, small talk…]
const NPC=[["ספרן הכוכבים","words","כל אות שתמצאו היא אבן אחת בשמיים. כשיש מספיק אותיות, הן נעשות מילה, ומילה נותנת כוח."],["אופת החלות","food","חלה טובה מתחילה בסבלנות."],["נפח הגבישים","smith","להב טוב לא מנצח לבד. היד שמחזיקה אותו מנצחת."],["שומרת הפונדק","inn","המיטות מוצעות, האח דולקת."],["שליח החורש","","רצתי כל הדרך מהחורש! בלוח המודעות יש עבודה לאמיצות."],["צורפת אבני החן","jewel","תעמדו קרוב ללפיד ותראו איך זה נוצץ."],["מגן השער","","השער הצפוני נפתח רק למי שמחזיקה ארבע חותמות כוכב."],["מרפאת הכפר","hall","נשימה עמוקה. כאן אף אחת לא לבד."],["דייג הנחל","fish","מתחת למים יש מערה, והיא שרה בלילה."],["סוחר השטיחים","market","שטיח, מפתח, מפה? אצלי הכול."],["כורה המכרות","mine","מתחת להר מישהו דופק על האבן. לא אני!"],["נגנית העוד","","כשאתן הולכות יחד, אפילו הצעדים שלכן נשמעים כמו שיר."],["רוקחת השיקויים","potion","אל תטעמו את הסגול."],["נסיך הבזים","","החול זוכר כל צעד. גם את שלכן."],["כוהנת הקרח","","המלכה לא תמיד הייתה קרה."],["מפקדת המשמר","","ליד כל פנס בטוח. בין הפנסים, להישאר ביחד."],["עלמה השכנה","","ג׳ינג׳י שלי תמיד חוזר בסוף. כמעט תמיד."],
["המלכה תפארת","",""],["תקתוק, שומר הזמן","",""],["צלצול","",""],["כרית הארמון","",""],["קפיץ","",""],["טיפי","",""],["חוטית","",""],["סבתא דליה","",""],["לולה","",""],["קפטן מלח","",""],["נמנמן, ספרן הלילה","",""],["דובון","",""],["פלומה","",""],["זהבה","",""],["צמרית","",""],["גלית","",""]]
# ------------------------------------------------------------------ story
const STORY={
"start":[["2","תראו בחלון. הכוכב מהמחברת שלי זז!"],["0","שלושה הבהובים. בדיוק כמו הנקישות ששמענו."],["1","רגע, הוא מנסה להגיד לנו משהו."],["lily","אני לילי, האור של הכוכב שלכן. בממלכת החלומות נגנבו תשע חותמות, ובלעדיהן אני נכבית."],["dudido","אוי ואבוי! טוב, אני בא. מישהו צריך להשגיח עליכן!"],["0","שלוש אחיות, כוכב אחד. קדימה."]],
"village":[["npc/6","מצאת את שתיהן. אני מוריד בפנייך את הקסדה, גבירתי הקטנה."],["2","עכשיו אנחנו מחפשות חותמות כוכב. ראית?"],["npc/6","הראשונה אצל סבא רימון, במערה שבחורש ממזרח. הוא היה חבר של כולם, עד שהחושך נכנס לו ללב."],["npc/6","לשוק יש כניסה ליד הכיכר. קנו שם שריון ראשון, או חפשו ציוד בתיבות שבדרך."],["1","חנויות קודם. אחר כך מערות."],["npc/6","ועוד דבר. הדרכים מלאות אנשים טובים שמחכים למישהו שיעצור לשאול מה שלומם. תעצרו. זה תמיד משתלם."],["2","רגע. כל הבתים ערים. איך זה שלא שמענו את פעמון הבוקר?"],["npc/6","מאז שהפעמון השתתק, הארנבת בחורש מסתובבת עם סרט משי בפה. אולי היא יודעת משהו."],["0","אני מסמנת לנו ביומן את פעמון הבוקר. אפשר לחזור אליו מתי שנרצה."]],
"grove":[["2","הכול פורח כאן. למה כל כך שקט?"],["0","היצורים מפחדים. נרגיע אותם, לא נשבור אותם."]],
"pre7":[["boss/7","מי דורך על השורשים שלי…","quake"],["2","סבא רימון, זה לא אתה שמדבר. זה החושך.","hush"],["1","תחזיק מעמד. זה ידגדג."]],
"post7":[["boss/7","אה… אני זוכר. אני זוכר אתכן, ואת השמש."],["lily","החותם הראשון! אני מרגישה חם."],["boss/7","המלכה בגן הנחשים נרדמה על החותם השני. לכו בעדינות."]],
"garden":[["1","ששש. האדמה זזה.","quake"],["0","לא לדרוך על זנבות. ברצינות."]],
"pre2":[["boss/2","ססיפור יפה באתן לספר לי?"],["0","סיפור על מלכה ששכחה שהגן אוהב אותה."],["boss/2","אז שהגן ישפוט!"]],
"post2":[["boss/2","הפרחים… הם חיכו לי כל הזמן הזה."],["2","תשקי אותם. זה כל מה שהם רוצים."],["lily","שתיים! השער המערבי אל המדבר ייפתח לכן."]],
"desert":[["dudido","חם! למה אף אחד לא אמר שחם?"],["1","כי היית נשאר בבית."]],
"pre0":[["boss/0","אלף שנה אני שומר. ממי, כבר שכחתי."],["2","ממי שפוחד מהחושך. אנחנו לא."]],
"post0":[["boss/0","אז אפשר… לנוח?"],["0","אפשר. אנחנו נשמור במקומך."],["lily","שלוש! הדרך אל הים פתוחה."]],
"coast":[["0","תקשיבו לגלים. הם שרים משהו."],["2","זה שיר ערש. והוא עצוב."]],
"pre5":[["boss/5","השיר שלי! מי לקח את סוף השיר?","gust"],["1","נעזור לך להיזכר. קצת ברעש."]],
"post5":[["boss/5","לה… לה… הנה הוא, הסוף."],["lily","ארבע! שער העיר הצפוני ייפתח."],["dudido","אני בוכה. זה מלח מהים."]],
"lanterns":[["1","יער בלילה. סוף סוף מקום בשבילי."],["2","להישאר ליד האור, ארבל."]],
"pre1":[["boss/1","הוּ. ילדות צריכות לישון בשעה הזו."],["1","גם ינשופים צריכים לפעמים."]],
"post1":[["boss/1","כמה זמן לא ישנתי… תודה. לילה טוב."],["lily","חמש! ההרים מחכים לכן בצפון."]],
"peaks":[["2","קר לי באצבעות. קשה למתוח קשת."],["0","קחי. כפפה שלי, אור קטן בפנים."]],
"pre6":[["boss/6","לכו. כל מי שמתקרב אליי קופא.","gust"],["0","אז נתקרב לאט."]],
"post6":[["boss/6","חם לי. שכחתי איך זה מרגיש."],["1","זה נקרא חיבוק."],["lily","שש! במזרח בוער הר הגחלת."]],
"ember":[["dudido","אני חוזר בי. במדבר היה נעים."],["1","לא לגעת בכתום. הכתום שורף."]],
"pre4":[["boss/4","אני נשרף ונולד, נשרף ונולד. ואף אחד לא נשאר לראות.","quake"],["2","אנחנו נשארות."]],
"post4":[["boss/4","אז הפעם אוולד בשקט."],["lily","שבע! מתחת להר נמצאים המכרות."]],
"mines":[["0","מישהו דופק באבן. שלוש דפיקות, הפסקה, שלוש.","knock"],["1","כמו דפיקה בדלת."]],
"pre3":[["boss/3","עצרו! האביר שומר על המכרה.","quake"],["1","ומי שומר על האביר?"],["boss/3","…מעולם לא שאלו אותי."]],
"post3":[["boss/3","לכו בשלום. ואם תרצו, אני שומר גם עליכן."],["lily","שמונה. נשאר רק ההיכל. אני מפחדת קצת."],["2","גם אנחנו. הולכות בכל זאת."]],
"temple":[["0","כאן השעון של כל החלומות."],["dudido","הוא עומד. שעון אמור לזוז, לא?"]],
"pre8":[["boss/8","אם הזמן יעצור, שום דבר יפה לא ייגמר. אתן לא מבינות?","bell"],["0","גם לילה יפה צריך להיגמר. אחרת אין בוקר."],["1","וגם אחיות קטנות גדלות."],["2","ביחד?"],["0","ביחד."]],
"post8":[["boss/8","אז… עד מחר?"],["2","עד מחר. ומחרתיים."],["lily","תשע חותמות. אתן רואות אותי? אני מאירה!"],["nila","ואני מאחורייך. במקום שלי. ועכשיו את יודעת."],["dudido","אני לא בוכה. אתן בוכות."],["0","הביתה. אמא בטח חושבת שאנחנו ישנות."]],
"end":[["2","הכוכב בחלון… הוא לא מהבהב יותר."],["0","והמחברת שלי שלמה. בעמוד האחרון, בתוך המסגרת, כתוב: לילה."],["2","תראו, על הקיר. מישהו מנופף."],["1","שלום לילה. לילה טוב, לילה."],["1","מחר נחזור? נשארו תיבות שלא פתחנו."],["0","מחר. לילה טוב, אחיות."]]}
