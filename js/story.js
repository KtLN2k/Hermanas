// Quests and their steps, following the design document (section 15).
// Each step: short (toast/journal), line (HUD), hint (Dudidu), target(G) -> {map, x, y} for markers.

const T = (map, x, y) => ({ map, x, y });

export const QUESTS = {
  prologue: {
    title: 'פרולוג: העיר, הבית, החדר',
    steps: [
      {
        short: 'להתעורר בחדר, ללכת, ולפתוח את התיק',
        line: (G) => (G.flag('walked') ? 'פתחו את התיק 🎒' : 'הזיזו את האחות כדי ללכת'),
        hint: 'קודם הולכים קצת, ואז פותחים את התיק בפינה.',
      },
      {
        short: 'להחליף בין האחיות ולמצוא לכל אחת את החפץ שלה',
        line: (G) => {
          const left = [];
          if (!G.flag('gotBook')) left.push('הספר של אביגיל');
          if (!G.flag('gotScooter')) left.push('הקורקינט של ארבל');
          if (!G.flag('gotDoll')) left.push('הבובה של אביה');
          return 'למצוא: ' + left.join(', ');
        },
        hint: 'כל אחת מחפשת את החפץ שלה! אביגיל ליד המיטה, ארבל ליד הדלת, אביה מתחת לשמיכה. מחליפים בדיוקנאות בצד.',
        target: (G) => (!G.flag('gotBook') ? T('room', 205, 262) : !G.flag('gotScooter') ? T('room', 905, 236) : T('room', 650, 300)),
      },
      {
        short: 'לראות את הכוכב בחלון',
        line: 'משהו קורה בחלון… ללכת לראות',
        hint: 'הכוכב שעל החלון נחלש. כדאי להתקרב.',
        target: () => T('room', 480, 200),
      },
      {
        short: 'לצאת לרחוב ולעזור לשכנה למצוא את החתול',
        line: (G) => (G.flag('catFound') ? 'להחזיר את פתיתה לשכנה' : G.flag('metNeighbor') ? 'לחפש את החתולה פתיתה בגינה' : 'לצאת לרחוב ולדבר עם השכנה'),
        hint: 'השכנה במרפסת מחפשת את החתולה שלה. אביה שומעת הכי טוב רחשים קטנים בשיחים!',
        target: (G) => (G.map && G.map.id === 'room' ? T('room', 860, 170) : G.flag('catFound') ? T('street', 700, 350) : G.flag('metNeighbor') ? T('street', 660, 760) : T('street', 700, 350)),
      },
      {
        short: 'לחזור הביתה, לחדר',
        line: 'הפנס כבה… לחזור הביתה לחדר',
        hint: 'הפנסים כבים כמו הכוכב. חוזרים הביתה, לחדר.',
        target: (G) => (G.map && G.map.id === 'street' ? T('street', 300, 340) : T('room', 480, 230)),
      },
      {
        short: 'להירדם יחד',
        line: 'ללכת למיטה ולהירדם',
        hint: 'לילי ביקשה עזרה. נכנסים למיטה ונרדמים יחד.',
        target: () => T('room', 290, 345),
      },
    ],
  },
  ch1: {
    title: 'פרק 1: יער הכריות',
    steps: [
      { short: 'לפגוש את נונה כרית', line: 'ללכת לבית־הכרית ולפגוש את נונה כרית', hint: 'יש בית רך ליד השביל. מישהי מחכה שם.', target: () => T('forest', 1000, 1730) },
      {
        short: 'לאסוף ניצוצות ראשונים',
        line: (G) => `לאסוף ניצוצות על השביל (${Math.min(G.state.flags.firstSparkles || 0, 8)}/8)`,
        hint: 'הניצוצות מנצנצים על השביל. עוברים לידם והם נאספים לבד.',
        target: (G) => G.map && G.map.nextSparkle ? G.map.nextSparkle(G) : null,
      },
      { short: 'קרב ראשון: כרית קופצת', line: 'כרית קופצת מבוהלת! להתקרב אליה', hint: 'הכרית הזאת לא רעה, רק מפוחדת. בקרב אפשר להרגיע אותה עם אביה.', target: () => T('forest', 1250, 1420) },
      {
        short: 'הכרית והקפיצה',
        line: (G) => (G.flag('bridge1') ? 'הגשר ירד!' : G.flag('crossed') ? 'למשוך את הידית בצד השני' : 'אחת מחזיקה את כרית־הקפיצה, השנייה קופצת'),
        hint: 'אחות אחת עומדת ליד הידיות ומחזיקה את הכרית. מחליפים לאחות אחרת, עולים על הכרית וקופצים!',
        target: (G) => (G.flag('crossed') ? T('forest', 1720, 960) : T('forest', 1300, 1262)),
      },
      { short: 'למצוא את הנוצה הראשונה של דודידו', line: 'נוצה אפורה מנצנצת ליד הנחל', hint: 'נוצה! של מי היא? היא ליד הנחל, בצד הצפוני.', target: () => T('forest', 1520, 900) },
      { short: 'הכוח של אביגיל: חוט קצר', line: 'לבדוק את העמוד ליד הקניון הרך (עם אביגיל)', hint: 'מערבה יש קניון רך ועמוד קשירה. אביגיל יודעת לחבר דברים.', target: () => T('forest', 760, 640) },
      { short: 'הכוח של ארבל: נסיעה קצרה', line: 'לבדוק את שביל השמיכות במזרח (עם ארבל)', hint: 'שביל השמיכות שוקע אם הולכים לאט. ארבל מהירה!', target: () => T('forest', 1960, 600) },
      { short: 'הכוח של אביה: צליל ליד סוד', line: 'משהו מנצנץ בגדר השיחים (עם אביה)', hint: 'בגדר השיחים בצפון־מערב יש נצנוץ קטן. אביה שומעת סודות.', target: () => T('forest', 900, 460) },
      {
        short: 'לחפש את הקן של דודידו',
        line: (G) => {
          const n = ['twigs', 'ribbon', 'down'].filter((p) => G.has('gifts', 'nest_' + p)).length;
          return n < 3 ? `לאסוף את חלקי הקן (${n}/3)` : 'להביא את חלקי הקן לעץ הגבוה';
        },
        hint: 'שלושה חלקים לקן: ענפים רכים במערב, סרט זהב במזרח, ופלומה במערה של אביה. ואז לעץ הגבוה בגבעה.',
        target: (G) => {
          if (!G.has('gifts', 'nest_twigs')) return T('forest', 300, 500);
          if (!G.has('gifts', 'nest_ribbon')) return T('forest', 2620, 600);
          if (!G.has('gifts', 'nest_down')) return T('forest', 980, 330);
          return T('forest', 1900, 440);
        },
      },
      { short: 'לעזור לדודידו', line: 'לבנות יחד את הקן', hint: 'ליד העץ הגבוה.', target: () => T('forest', 1900, 440) },
      {
        short: 'להדליק את הכוכב של היער',
        line: (G) => `שלוש אחיות על שלושת הכוכבים (${G.map && G.map.platesDown ? G.map.platesDown(G) : 0}/3)`,
        hint: 'מעמידים כל אחות על כוכב אחד. מחליפים, והאחות שהשארתם נשארת לעמוד שם!',
        target: () => T('forest', 1600, 360),
      },
    ],
  },
  ch1done: {
    title: 'חלומות חוזרים',
    steps: [
      { short: 'לטייל ביער, להרגיע יצורים ולמצוא נוצות', line: (G) => `נוצות: ${G.state.feathers}/5 · פרק 2 בקרוב`, hint: 'הכוכב דולק! אפשר לחפש נוצות, להרגיע יצורים ולפתוח את החדר הסודי של אבני הצוות.' },
    ],
  },
};

export function currentTarget(G) {
  const q = QUESTS[G.state.quest];
  const st = q && q.steps[G.state.step];
  if (!st || !st.target) return null;
  return st.target(G);
}

// Items, so the bag can show names and descriptions.
export const ITEMS = {
  items: {
    bread: { icon: '🍞', name: 'לחם חם', text: 'מחזיר חיים לאחות אחת.' },
    dew: { icon: '💧', name: 'טיפת טל', text: 'מחזירה כוח מיוחד.' },
    starstrip: { icon: '🎗️', name: 'סרט זוהר', text: 'מושך ניצוצות קרובים לכמה שניות.' },
    bubble: { icon: '🫧', name: 'בועת נשימה', text: 'לצלילה קצרה. (בים השמיכות)' },
    smallmap: { icon: '🗺️', name: 'מפה קטנה', text: 'מסמנת נוצה אחת באזור.' },
  },
  materials: {
    thread: { icon: '🧵', name: 'חוט חלום', text: 'לתיקון בגדים ולבניית גשרים.' },
    starbutton: { icon: '⭐', name: 'כפתור כוכב', text: 'מטבע נדיר. קונים בו בגדים מיוחדים.' },
    teamstone: { icon: '🔷', name: 'אבן צוות', text: 'נמצאת רק במשימות שדורשות יותר מאחות אחת.' },
  },
  gifts: {
    book: { icon: '📘', name: 'הספר של אביגיל', text: 'ספר על כוכבים. אביגיל קוראת בו לפני השינה.' },
    scooter: { icon: '🛴', name: 'הקורקינט של ארבל', text: 'ורוד ומהיר. ארבל לא יוצאת בלעדיו.' },
    doll: { icon: '🧸', name: 'הבובה של אביה', text: 'בובה קטנה ורכה. אביה ישנה איתה.' },
    sticker: { icon: '🌟', name: 'מדבקת כוכב', text: 'מתנה מהמוכרת בחנות הפנסים.' },
    nest_twigs: { icon: '🪵', name: 'ענפים רכים', text: 'חלק מהקן של דודידו.' },
    nest_ribbon: { icon: '🎀', name: 'סרט זהב', text: 'חלק מהקן של דודידו.' },
    nest_down: { icon: '☁️', name: 'פלומה רכה', text: 'חלק מהקן של דודידו.' },
    pillowcase: { icon: '🧺', name: 'ציפית קטנה', text: 'מתנה לחבר. נונה אוהבת דברים רכים.' },
  },
};

export const CLOTHES = {
  pillowhat: { icon: '🎩', name: 'כובע כרית', text: 'ביער הכריות: קפיצה רכה יותר.', who: 'כולן' },
  sparkcoat: { icon: '🧥', name: 'מעיל גשם של ניצוצות', text: 'בגשם של ניצוצות, אוספים יותר.', who: 'כולן' },
  windscarf: { icon: '🧣', name: 'צעיף רוח', text: 'לארבל. ברוח חזקה היא לא נדחפת.', who: 'ארבל' },
  dudiduscarf: { icon: '🧶', name: 'צעיף כמו של דודידו', text: 'מוסתר. אחרי שאוספים את כל הנוצות.', who: 'כולן' },
};

export const MEMORIES = [
  { id: 'm_room', title: 'הערב בחדר', text: 'שלוש מיטות, ציור כוכב על החלון, וצעצוע שזז לבד.' },
  { id: 'm_cat', title: 'פתיתה בשיח', text: 'אביה שמעה מיאו קטן, ופתיתה חזרה הביתה.' },
  { id: 'm_nona', title: 'התה של נונה', text: 'נונה כרית מלמדת לנוח, גם כשיש הרבה מה לעשות.' },
  { id: 'm_nest', title: 'הקן של דודידו', text: 'שלושה חלקים, שלוש אחיות, וקן אחד חדש.' },
  { id: 'm_star', title: 'הכוכב של היער', text: 'שלוש אחיות על שלושה כוכבים. האור חזר.' },
  { id: 'm_team', title: 'אבן הצוות', text: 'דלת שנפתחת רק כשכולן יחד.' },
];
