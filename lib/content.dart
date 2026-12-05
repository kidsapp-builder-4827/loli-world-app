import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import 'persona.dart';
import 'spoken.dart';

class Q {
  final String subject, _prompt;
  String get prompt => personalize(_prompt);
  /// Text used to find the recorded clip: name-free for any child other than the hero.
  String clipPrompt() => Persona.isDefaultHero ? prompt : personalize(_prompt, name: Persona.female ? 'صديقتنا' : 'صديقنا');
  String get rawPrompt => _prompt;
  final String? visual, speak, speakLang;
  final List<String> options;
  final int answer;
  final bool emojiOptions;
  Q(this.subject, this._prompt, this.options, this.answer, {this.visual, this.speak, this.speakLang, this.emojiOptions = false});
}

Q shuffledQ(Q q, Random r) {
  final correct = q.options[q.answer];
  final o = List<String>.from(q.options)..shuffle(r);
  return Q(q.subject, q.prompt, o, o.indexOf(correct), visual: q.visual, speak: q.speak, speakLang: q.speakLang, emojiOptions: q.emojiOptions);
}

// ---------------- Stories ----------------
class Choice {
  final String label;
  final int go;
  const Choice(this.label, this.go);
}

class Pg {
  final String raw, scene;
  String get text => personalize(raw);
  /// true when the text changes with the child's name or gender
  bool get personal => raw.contains('{');
  final List<Choice> choices;
  final int? next; // null = next page, -1 = end
  final String? audio; // narration clip name, e.g. n01_0 (file audio/n01_0.mp3 in the content repo)
  const Pg(this.raw, this.scene, {this.choices = const [], this.next, this.audio});
}

class Story {
  final String id, _title, emoji, type, subject;
  String get title => personalize(_title);
  final List<String> tags;
  final List<Pg> pages;
  final Q? quiz;
  const Story(this.id, this._title, this.emoji, this.type, this.subject, this.tags, this.pages, {this.quiz});
}

final List<Story> stories = [
  Story('s1', 'لولي والزهرة العطشانة', '🌻', 'edu', 'science', ['nature', 'animals'], const [
    Pg('في صباح جميل، طارت لولي النحلة فوق الحديقة.', '🐝🌤️🌳', audio: 's1_0'),
    Pg('رأت لولي زهرة صفراء صغيرة. كانت الزهرة حزينة وأوراقها منحنية.', '🌻😢', audio: 's1_1'),
    Pg('قالت الزهرة: أنا عطشانة يا لولي. لم تمطر السماء منذ أيام.', '🌻💧', audio: 's1_2'),
    Pg('طارت لولي إلى {صديقها|صديقتها} {n} وقالت: هيا نساعد الزهرة!', '🐝👦', audio: 's1_3'),
    Pg('{أحضر|أحضرت} {n} دلواً صغيراً من الماء، و{سقى|سقت} الزهرة بهدوء.', '👦🪣💦', audio: 's1_4'),
    Pg('بعد قليل رفعت الزهرة رأسها وابتسمت. شكراً لكما!', '🌻😊', audio: 's1_5'),
    Pg('عرفت لولي أن النباتات تحتاج إلى الماء والشمس لتنمو. النهاية.', '🐝☀️🌱', audio: 's1_6'),
  ], quiz: Q('science', 'ماذا تحتاج النبتة لتنمو؟', ['الماء والشمس', 'الحلوى', 'الألعاب'], 0, visual: '🌱')),
  Story('s2', '{n} وفرشاة الأسنان', '🪥', 'edu', 'life', ['art', 'animals'], const [
    Pg('كان{|ت} {n} لا {يحب|تحب} تنظيف {أسنانه|أسنانها} قبل النوم.', '👦😒', audio: 's2_0'),
    Pg('في الليل، جاءت لولي النحلة وهمست: أنا أرى شيئاً صغيراً في فمك!', '🐝🔍', audio: 's2_1'),
    Pg('هذه جراثيم صغيرة تحب السكر. إنها تؤذي الأسنان.', '🦠🍬', audio: 's2_2'),
    Pg('{أخذ|أخذت} {n} فرشاة الأسنان و{فرك|فركت} {أسنانه|أسنانها} بلطف: فوق وتحت، يميناً ويساراً.', '👦🪥✨', audio: 's2_3'),
    Pg('اختفت الجراثيم وصارت أسنانه تلمع مثل النجوم.', '😁⭐', audio: 's2_4'),
    Pg('من ذلك اليوم، {ينظف|تنظف} {n} {أسنانه|أسنانها} كل صباح وكل مساء. النهاية.', '🌙🪥', audio: 's2_5'),
  ], quiz: Q('life', 'كم مرة ننظف أسناننا في اليوم؟', ['مرتين', 'مرة في الشهر', 'لا ننظفها'], 0, visual: '🪥')),
  Story('s3', 'حرف الباء والبطة', '🦆', 'edu', 'arabic', ['animals', 'nature'], const [
    Pg('عند البحيرة عاشت بطة صغيرة اسمها بسمة.', '🦆🏞️', audio: 's3_0'),
    Pg('قالت بسمة: أنا أحب الحرف الذي يبدأ به اسمي. إنه حرف الباء.', '🦆💬', audio: 's3_1'),
    Pg('حرف الباء له نقطة واحدة تحت الحرف. باء، باء، باء.', 'ب', audio: 's3_2'),
    Pg('وجدت لولي أشياء كثيرة تبدأ بالباء: بطة، بحر، برتقالة، بالون.', '🦆🌊🍊🎈', audio: 's3_3'),
    Pg('ضحكت بسمة وقالت: ما أجمل حرف الباء! النهاية.', '🦆😄', audio: 's3_4'),
  ], quiz: Q('arabic', 'أي كلمة تبدأ بحرف الباء؟', ['بطة', 'قمر', 'شمس'], 0, visual: 'ب')),
  Story('s4', 'الأرنب الصادق', '🐰', 'interactive', 'life', ['animals'], const [
    Pg('كسر الأرنب زيزو كوب أمه بالخطأ وهو يلعب.', '🐰🥛💥', audio: 's4_0'),
    Pg('جاءت الأم وسألت: من كسر الكوب؟ ماذا يفعل زيزو؟', '🐰👩', audio: 's4_1', choices: [Choice('يقول الحقيقة', 2), Choice('يقول لا أعرف', 4)]),
    Pg('قال زيزو: أنا كسرته يا أمي، أنا آسف.', '🐰💛', audio: 's4_2', next: 3),
    Pg('ابتسمت الأم وقالت: أنا أحب الصادقين. تعال نجمع الزجاج معاً. نهاية جميلة!', '🐰🤗', audio: 's4_3', next: -1),
    Pg('قال زيزو: لا أعرف. لكن قلبه صار ثقيلاً وحزيناً طوال اليوم.', '🐰😟', audio: 's4_4', next: 5),
    Pg('في المساء قال زيزو الحقيقة لأمه. سامحته وقالت: الصدق دائماً أفضل. نهاية.', '🐰🌙', audio: 's4_5', next: -1),
  ], quiz: Q('life', 'ماذا نفعل إذا أخطأنا؟', ['نقول الحقيقة', 'نخبئ الخطأ', 'نلوم غيرنا'], 0, visual: '💛')),
  Story('s5', 'رحلة لولي إلى القمر', '🚀', 'interactive', 'science', ['space'], const [
    Pg('{بنى|بنت} {n} صاروخاً من الكرتون، وركبت {معه|معها} لولي النحلة.', '🚀👦🐝', audio: 's5_0'),
    Pg('أخذ الصاروخ يرتفع في السماء. ثلاثة، اثنان، واحد، انطلق!', '🚀🔥', audio: 's5_1'),
    Pg('رأيا في الطريق نجوماً كثيرة. أين يذهبان أولاً؟', '⭐🌌', audio: 's5_2', choices: [Choice('إلى القمر', 3), Choice('إلى كوكب أحمر', 5)]),
    Pg('هبطا على القمر. كان رمادياً وهادئاً وفيه حفر كثيرة.', '🌕👣', audio: 's5_3', next: 4),
    Pg('{نظر|نظرت} {n} إلى الأرض {فرآها|فرأتها} زرقاء وجميلة. ثم عادا إلى البيت. نهاية.', '🌍💙', audio: 's5_4', next: -1),
    Pg('وصلا إلى كوكب أحمر كبير مثل الرمل. {قفز|قفزت} {n} فرحاً.', '🪐🔴', audio: 's5_5', next: 6),
    Pg('التقطا صورة جميلة ثم رجعا إلى الأرض سالمين. نهاية.', '📸🌍', audio: 's5_6', next: -1),
  ], quiz: Q('science', 'أي شيء يدور حول الأرض؟', ['القمر', 'الغيمة', 'الجبل'], 0, visual: '🌕')),
  Story('s6', 'خلوده وحفلة الألوان', '🎨', 'interactive', 'logic', ['art'], const [
    Pg('أرادت خلوده أن ترسم صورة لحفلة العيد.', '🎨🎉', audio: 's6_0'),
    Pg('أمامها ثلاثة ألوان. أي لون تبدأ به؟', '🔴🔵🟡', audio: 's6_1', choices: [Choice('الأحمر', 2), Choice('الأزرق', 3)]),
    Pg('رسمت بالوناً أحمر كبيراً، وكان يشبه التفاحة!', '🎈🍎', audio: 's6_2', next: 4),
    Pg('رسمت سماء زرقاء كبيرة، وكانت تشبه البحر!', '🌊☁️', audio: 's6_3', next: 4),
    Pg('خلطت الأزرق مع الأصفر فظهر اللون الأخضر! ما أجمل السحر!', '🔵➕🟡🟰🟢', audio: 's6_4'),
    Pg('فرح الجميع بالصورة وصفقوا لخلوده. نهاية.', '👏🖼️', audio: 's6_5', next: -1),
  ], quiz: Q('logic', 'أزرق مع أصفر يعطينا لوناً...', ['أخضر', 'أحمر', 'أسود'], 0, visual: '🔵🟡')),
  Story('s7', 'العداد السحري', '🔢', 'edu', 'math', ['space', 'art'], const [
    Pg('{وجد|وجدت} {n} عصا سحرية تعدّ الأشياء.', '👦🪄', audio: 's7_0'),
    Pg('لوّح بها فظهرت نجمة واحدة. واحد!', '⭐', audio: 's7_1'),
    Pg('لوّح مرة أخرى فظهرت نجمتان. اثنان!', '⭐⭐', audio: 's7_2'),
    Pg('ثم ثلاث نجوم، ثم أربع، ثم خمس نجوم تلمع في السماء.', '⭐⭐⭐⭐⭐', audio: 's7_3'),
    Pg('قالت لولي: كم نجمة رأينا في النهاية؟ خمس نجوم! النهاية.', '🐝5️⃣', audio: 's7_4'),
  ], quiz: Q('math', 'اثنان زائد ثلاثة يساوي؟', ['5', '4', '6'], 0, visual: '⭐⭐ ➕ ⭐⭐⭐')),
  Story('s8', 'الصديق الجديد', '🤝', 'interactive', 'life', ['animals'], const [
    Pg('في الحديقة جلس طفل جديد وحده ولم يلعب مع أحد.', '🧒😔🌳', audio: 's8_0'),
    Pg('{رآه|رأته} {n} ومعه كرة. ماذا {يفعل|تفعل} {n}؟', '👦⚽', audio: 's8_1', choices: [Choice('يدعوه للعب', 2), Choice('يلعب وحده', 4)]),
    Pg('{قال|قالت} {n}: هل تلعب معي؟ ابتسم الطفل وقال: نعم!', '👦🧒😀', audio: 's8_2', next: 3),
    Pg('لعبا معاً وضحكا كثيراً، وأصبحا صديقين. نهاية سعيدة!', '⚽🤝🎉', audio: 's8_3', next: -1),
    Pg('{لعب|لعبت} {n} {وحده|وحدها}، لكن{ه|ها} لم {يفرح|تفرح} كثيراً. {فكّر|فكّرت} قليلاً.', '👦🤔', audio: 's8_4', next: 5),
    Pg('{عاد|عادت} {n} و{دعا|دعت} الطفل للعب. وكانت اللعبة أجمل بكثير. نهاية.', '⚽🧒👦', audio: 's8_5', next: -1),
  ], quiz: Q('life', 'ماذا نفعل مع طفل جديد وحده؟', ['ندعوه للعب', 'نتجاهله', 'نبعده'], 0, visual: '🤝')),
  Story('s9', 'نقول بسم الله', '🌙', 'edu', 'religion', ['animals'], const [
    Pg('{جلس|جلست} {n} على المائدة وكان{|ت} {جائعاً|جائعة} جداً.', '👦🍽️', audio: 's9_0'),
    Pg('قالت {أمه|أمها}: {انتظر|انتظري} يا {n}، ماذا نقول قبل أن نأكل؟', '👩💬', audio: 's9_1'),
    Pg('{ابتسم|ابتسمت} {n} و{قال|قالت}: بسم الله. ثم {أكل|أكلت} بهدوء.', '👦😋', audio: 's9_2'),
    Pg('وبعد أن شبع قال: الحمد لله. فرحت الأم كثيراً. النهاية.', '👩💛', audio: 's9_3'),
  ], quiz: Q('religion', 'ماذا نقول قبل الأكل؟', ['بسم الله', 'مع السلامة', 'تصبح على خير'], 0, visual: '🍽️')),
];

class GameDef {
  final String id, title, emoji, type, subject;
  final List<String> tags;
  const GameDef(this.id, this.title, this.emoji, this.type, this.subject, this.tags);
}

const games = [
  GameDef('g_ar', 'ألعاب الحروف', '🔤', 'quiz', 'arabic', ['art']),
  GameDef('g_math', 'ألعاب الأرقام', '🔢', 'quiz', 'math', ['space']),
  GameDef('g_sci', 'اسأل العلماء', '🔬', 'quiz', 'science', ['nature', 'animals', 'space']),
  GameDef('g_en', 'كلمات إنجليزية', '🅰️', 'quiz', 'english', ['animals']),
  GameDef('g_life', 'مهارات الحياة', '🌟', 'quiz', 'life', ['animals']),
  GameDef('g_logic', 'ألوان وأشكال وألغاز', '🧩', 'quiz', 'logic', ['art']),
  GameDef('g_rel', 'قيمنا الجميلة', '🕌', 'quiz', 'religion', ['animals']),
  GameDef('g_mem', 'لعبة الذاكرة', '🃏', 'memory', 'logic', ['animals', 'dino']),
  GameDef('g_pop', 'فرقعة البالونات', '🎈', 'bubbles', 'arabic', ['art', 'sports']),
  GameDef('g_odd', 'اكتشف المختلف', '🔍', 'odd', 'logic', ['animals', 'sea', 'cars']),
  GameDef('g_order', 'رتّب الأحداث', '🪜', 'order', 'logic', ['nature']),
  GameDef('g_honey', 'اجمع العسل', '🍯', 'honey', 'logic', ['animals', 'nature']),
  GameDef('g_whack', 'امسك النحلة', '🐝', 'whack', 'logic', ['animals']),
  GameDef('g_count', 'عدّ معي', '🔢', 'count', 'math', ['space']),
  GameDef('g_simon', 'لولي تقول', '🎵', 'simon', 'logic', ['art']),
  GameDef('g_chest', 'صندوق المفاجآت', '🎁', 'chest', 'logic', ['art']),
  GameDef('g_magic', 'لولي السحرية', '✨', 'magic', 'logic', ['art', 'space']),
  GameDef('g_color', 'لوحة الألوان', '🖍️', 'coloring', 'logic', ['art']),
];

/// Streak milestone day -> [emoji, sticker name] for the sticker album.
const stickerMilestones = {
  3: ['🌟', 'ملصق النجمة'],
  7: ['🏅', 'ملصق الميدالية'],
  14: ['💎', 'ملصق الماسة'],
  30: ['👑', 'ملصق التاج'],
};


/// Calm bedtime stories (tag 'calm'): slow pace, no quiz, gentle endings. Narration clips c1_0...
final List<Story> calmStories = [
  Story('c1', 'لولي والقمر النائم', '🌙', 'calm', 'life', ['calm', 'space'], const [
    Pg('في المساء الهادئ، طارت لولي النحلة الصغيرة ببطء في السماء.', '🐝🌆', audio: 'c1_0'),
    Pg('رأت القمر الكبير يتثاءب ويستعد للنوم بين النجوم.', '🌙😴', audio: 'c1_1'),
    Pg('قالت لولي بهدوء: تصبح على خير يا قمر. شكراً على ضوئك الجميل.', '🐝🌙', audio: 'c1_2'),
    Pg('ابتسم القمر وقال: تصبحين على خير يا لولي. سأحرس السماء حتى الصباح.', '🌙✨', audio: 'c1_3'),
    Pg('عادت لولي إلى بيتها الصغير، وغطت نفسها ببطانيتها الدافئة.', '🏠🛏️', audio: 'c1_4'),
    Pg('أغمضت لولي عينيها ونامت، والقمر يضيء النافذة بهدوء. النهاية.', '😴🌙', audio: 'c1_5'),
  ]),
  Story('c2', 'النجمة الصغيرة التي لم تخف', '⭐', 'calm', 'life', ['calm', 'space'], const [
    Pg('كانت هناك نجمة صغيرة ترتجف قليلاً عندما يحل الظلام.', '⭐🌌', audio: 'c2_0'),
    Pg('قالت النجمة الكبيرة بهدوء: الظلام صديقنا، إنه وقت الراحة والهدوء.', '🌟💬', audio: 'c2_1'),
    Pg('أغمضت النجمة الصغيرة عينيها، وسمعت صوت النسيم اللطيف.', '🌬️⭐', audio: 'c2_2'),
    Pg('شعرت بالدفء والأمان، وكل النجوم حولها تنام بهدوء.', '⭐😌', audio: 'c2_3'),
    Pg('في الصباح استيقظت النجمة الصغيرة سعيدة، ولم تعد تخاف أبداً.', '🌅⭐', audio: 'c2_4'),
    Pg('صارت تقول كل مساء: الليل جميل وهادئ. تصبحون على خير. النهاية.', '🌙💤', audio: 'c2_5'),
  ]),
  Story('c3', 'سرير السحابة الناعمة', '☁️', 'calm', 'life', ['calm', 'nature'], const [
    Pg('في يوم جميل، تعبت لولي من اللعب والطيران منذ الصباح.', '🐝😊', audio: 'c3_0'),
    Pg('نادتها سحابة ناعمة بيضاء: تعالي يا لولي، استريحي عندي قليلاً.', '☁️💬', audio: 'c3_1'),
    Pg('جلست لولي على السحابة، فكانت ناعمة مثل القطن ودافئة مثل الحليب.', '☁️🥛', audio: 'c3_2'),
    Pg('أغمضت لولي عينيها، وحلمت بحديقة مليئة بالزهور الملونة.', '🌸🌼🌷', audio: 'c3_3'),
    Pg('عندما استيقظت، كانت تشعر بالراحة والسعادة.', '🐝😌', audio: 'c3_4'),
    Pg('شكرت لولي السحابة، وقالت: الراحة تمنحنا قوة جديدة. النهاية.', '☁️💛', audio: 'c3_5'),
  ]),
];

/// Seasonal stories (Ramadan and Eid). Shown only while their season window is active.
final List<Story> seasonStories = [
  Story('rm1', 'لولي وفانوس رمضان', '🏮', 'season', 'religion', ['ramadan'], const [
    Pg('جاء رمضان! علّقت لولي فانوساً ملوناً عند باب بيتها الصغير.', '🏮🐝', audio: 'rm1_0'),
    Pg('قالت لولي: رمضان شهر الخير، نصوم فيه ونساعد الناس.', '🌙💛', audio: 'rm1_1'),
    Pg('عند الغروب، سمعت لولي أذان المغرب، فقالت: حان وقت الإفطار!', '🕌🌇', audio: 'rm1_2'),
    Pg('أكلت لولي تمرة وشربت ماء بارداً، وقالت: الحمد لله.', '🌴🥛', audio: 'rm1_3'),
    Pg('بعد الإفطار، زارت لولي جيرانها وقدّمت لهم حلوى رمضان.', '🍪🏠', audio: 'rm1_4'),
    Pg('نامت لولي سعيدة، وفانوسها يضيء ويقول: رمضان كريم. النهاية.', '🏮🌙', audio: 'rm1_5'),
  ]),
  Story('rm2', 'صحن التمر الكبير', '🌴', 'season', 'religion', ['ramadan'], const [
    Pg('في أول يوم من رمضان، وجدت لولي صحن تمر كبيراً على الطاولة.', '🌴🍽️', audio: 'rm2_0'),
    Pg('قالت أمها: هذا التمر لكل العائلة عند الإفطار يا لولي.', '👩‍👧💬', audio: 'rm2_1'),
    Pg('فكرت لولي قليلاً، ثم أخذت ثلاث تمرات لجارتها العجوز.', '🐝🏠', audio: 'rm2_2'),
    Pg('قالت الجارة بفرح: بارك الله فيك يا لولي! وأعطتها دعوة جميلة.', '👵💛', audio: 'rm2_3'),
    Pg('عند الإفطار، أكلت لولي التمر مع عائلتها، وكان ألذ تمر في الدنيا.', '🌇🌴', audio: 'rm2_4'),
    Pg('تعلمت لولي أن العطاء في رمضان يجعل القلب سعيداً. النهاية.', '💛🌙', audio: 'rm2_5'),
  ]),
  Story('rm3', 'خلوده والنجمة الرمضانية', '⭐', 'season', 'religion', ['ramadan'], const [
    Pg('في ليلة رمضانية جميلة، جلست خلوده مع لولي تحت النجوم.', '🌟🐝', audio: 'rm3_0'),
    Pg('قالت خلوده: انظري يا لولي! النجوم تلمع مثل الفوانيس.', '⭐🏮', audio: 'rm3_1'),
    Pg('قالت لولي: في رمضان نقرأ القرآن ونصلي ونكون طيبين.', '📖🕌', audio: 'rm3_2'),
    Pg('قرأت خلوده سورة قصيرة بصوت جميل، وصفقت لها لولي.', '📖👏', audio: 'rm3_3'),
    Pg('ثم صنعت الصديقتان بطاقة مكتوب عليها: رمضان كريم.', '✉️🌙', audio: 'rm3_4'),
    Pg('وعدت خلوده أن تنهي حفظ سورتها قبل العيد. النهاية.', '⭐💪', audio: 'rm3_5'),
  ]),
  Story('eid1', 'صباح العيد', '🎉', 'season', 'religion', ['eid'], const [
    Pg('استيقظت لولي مبكراً. اليوم يوم العيد!', '🌅🎉', audio: 'eid1_0'),
    Pg('لبست لولي ملابسها الجديدة، وقالت: عيد مبارك!', '👗🐝', audio: 'eid1_1'),
    Pg('صافحت لولي أهلها وقالت لهم: كل عام وأنتم بخير.', '🤝💛', audio: 'eid1_2'),
    Pg('أخذت لولي العيدية، واشترت بها لعبة وحلوى.', '🪙🍬', audio: 'eid1_3'),
    Pg('ثم لعبت مع أصدقائها في الحديقة حتى المساء.', '⚽🌳', audio: 'eid1_4'),
    Pg('قالت لولي: العيد أجمل عندما نفرح مع من نحب. النهاية.', '🎉💛', audio: 'eid1_5'),
  ]),
  Story('eid2', 'حلوى العيد للجميع', '🍪', 'season', 'religion', ['eid'], const [
    Pg('في ثاني أيام العيد، صنعت لولي حلوى كثيرة مع أمها.', '🍪👩‍👧', audio: 'eid2_0'),
    Pg('قالت لولي: سأأخذ حلوى لأصدقائي الذين لم أرهم اليوم.', '🐝💭', audio: 'eid2_1'),
    Pg('طارت لولي من بيت إلى بيت، ووزعت الحلوى على الجميع.', '🏠🍪', audio: 'eid2_2'),
    Pg('قال الأصدقاء معاً: شكراً يا لولي! عيدك مبارك!', '👦👧🎉', audio: 'eid2_3'),
    Pg('عادت لولي إلى بيتها، وقلبها مليء بالفرح.', '🐝💛', audio: 'eid2_4'),
    Pg('تعلمت لولي أن مشاركة الفرح تجعل العيد أحلى. النهاية.', '🎉🌙', audio: 'eid2_5'),
  ]),
];

/// A festive season window (Ramadan, Eid). Dates come from packs/season.json in the content repo,
/// with a bundled copy as fallback, so the window can move without an app update.
class Season {
  final String id, title, emoji;
  final DateTime start, end; // inclusive
  const Season(this.id, this.title, this.emoji, this.start, this.end);
  bool activeOn(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }
  static Season? fromJson(Map j) {
    try {
      DateTime p(String s) {
        final x = s.split('-');
        return DateTime(int.parse(x[0]), int.parse(x[1]), int.parse(x[2]));
      }
      return Season(j['id'] as String, j['title'] as String, j['emoji'] as String? ?? '🌙', p(j['start'] as String), p(j['end'] as String));
    } catch (_) {
      return null;
    }
  }
}

/// The season that is active today, if any. [cfg] is the parsed season.json.
Season? currentSeason(Map<String, dynamic>? cfg, [DateTime? now]) {
  if (cfg == null) return null;
  final d = now ?? DateTime.now();
  for (final e in (cfg['seasons'] as List? ?? [])) {
    final s = Season.fromJson(Map<String, dynamic>.from(e));
    if (s != null && s.activeOn(d)) return s;
  }
  return null;
}

/// Quran chapters bundled in assets/quran.json (Al-Fatiha + short surahs 93-114).
/// Text: Quran.com API v4 text_uthmani, diffed verse-by-verse against Tanzil Uthmani with zero
/// letter mismatches (Dec 5, 2026). Text only; no verse audio.
class QuranChapter {
  final int n;
  final String nameAr;
  final List<String> verses;
  const QuranChapter(this.n, this.nameAr, this.verses);
}

List<QuranChapter>? _quranCache;
Future<List<QuranChapter>> loadQuran() async {
  if (_quranCache != null) return _quranCache!;
  final body = await rootBundle.loadString('assets/quran.json');
  final j = jsonDecode(body);
  _quranCache = [
    for (final c in (j['chapters'] as List))
      QuranChapter((c['n'] as num).toInt(), c['name_ar'] as String, List<String>.from(c['verses'] as List))
  ];
  return _quranCache!;
}

/// The basmala as verified in the bundled copy (Al-Fatiha 1:1). Null until loadQuran() ran.
String? quranBasmala() => _quranCache == null ? null : _quranCache!.first.verses.first;

const emojiPools = {
  'animals': ['🐘', '🦁', '🐯', '🐵', '🐼', '🐸', '🐧', '🦒'],
  'sea': ['🐠', '🐙', '🦀', '🐳', '🐬', '🦈', '🐡', '🦑'],
  'cars': ['🚗', '🚕', '🚌', '🚒', '🚓', '🚜', '🚑', '🏎️'],
  'dino': ['🦖', '🦕', '🐊', '🦎', '🐢', '🐍', '🐉', '🦜'],
};

const orderSets = [
  ['نزرع البذرة', '🌰', 'نسقيها بالماء', '💧', 'تخرج الزهرة', '🌸'],
  ['نغسل الأيدي', '🧼', 'نجلس إلى المائدة', '🍽️', 'نأكل الطعام', '😋'],
  ['نلبس البيجاما', '👕', 'ننظف الأسنان', '🪥', 'ننام بهدوء', '😴'],
  ['نخلط العجين', '🥣', 'نخبز الخبز', '🔥', 'نأكل الخبز الساخن', '🍞'],
  ['تشرق الشمس', '🌅', 'نذهب إلى المدرسة', '🎒', 'نعود إلى البيت', '🏠'],
];

/// 4-step sequences for order game levels 3-4.
const orderSets4 = [
  ['نضع الدقيق والماء', '🥣', 'نعجن العجين', '🤲', 'نخبزه في الفرن', '🔥', 'نأكل الخبز', '🍞'],
  ['نستيقظ من النوم', '⏰', 'ننظف أسناننا', '🪥', 'نأكل الفطور', '🍳', 'نذهب إلى المدرسة', '🎒'],
  ['نحفر حفرة صغيرة', '🕳️', 'نضع البذرة', '🌰', 'نسقيها بالماء', '💧', 'تنمو الشجرة', '🌳'],
  ['نرتدي ملابس السباحة', '🩱', 'نضع واقي الشمس', '🧴', 'ننزل إلى الماء', '🏊', 'نجفف أجسامنا', '🧺'],
  ['نكتب الرسالة', '✉️', 'نضعها في الظرف', '📩', 'نضعها في البريد', '📮', 'تصل إلى صديقنا', '💌'],
  ['نجمع الملابس المتسخة', '🧺', 'نضعها في الغسالة', '🫧', 'ننشرها في الشمس', '☀️', 'نطويها ونرتبها', '👕'],
  ['نقرأ الوصفة', '📖', 'نجهز المكونات', '🥚', 'نخلط الكعكة', '🥣', 'نزينها ونأكلها', '🎂'],
  ['تتكون الغيوم', '☁️', 'يهطل المطر', '🌧️', 'تجري الأنهار', '🏞️', 'تشرق الشمس وقوس قزح', '🌈'],
];

/// 5-step sequences for order game level 5.
const orderSets5 = [
  ['نزرع البذرة', '🌰', 'تخرج البراعم', '🌱', 'يكبر النبات', '🌿', 'تتفتح الزهرة', '🌸', 'نقطف الثمرة', '🍎'],
  ['نستيقظ مبكراً', '⏰', 'نرتب السرير', '🛏️', 'نغسل وجوهنا', '🚿', 'نأكل الفطور', '🍳', 'نلبس ونخرج للمدرسة', '🎒'],
  ['نشتري الطحين', '🛒', 'نعجن ونقطع الكوكيز', '🍪', 'نخبزه في الفرن', '🔥', 'نتركه يبرد', '❄️', 'نشاركه مع الأصدقاء', '👫'],
  ['نكتب قائمة الهدايا', '📝', 'نذهب إلى المتجر', '🏪', 'نختار الهدية', '🎁', 'نغلفها بورق جميل', '🎀', 'نقدمها لصديقنا', '🤗'],
  ['نجهز العدة', '🧰', 'نقص الخشب', '🪚', 'نركب القطع', '🔨', 'نطليها باللون', '🎨', 'يكتمل بيت العصافير', '🐦'],
  ['نغسل الخضار', '🥬', 'نقطعها قطعاً صغيرة', '🔪', 'نخلط السلطة', '🥗', 'نضعها على المائدة', '🍽️', 'نأكلها مع العائلة', '👨‍👩‍👧'],
];

const companionRiddles = [
  ['شيء له أسنان ولا يعض، ما هو؟', 'المشط'],
  ['له عين ولا يرى، ما هو؟', 'الإبرة'],
  ['يمشي بلا رجلين ويبكي بلا عينين، ما هو؟', 'السحاب'],
  ['شيء كلما أخذت منه كبر، ما هو؟', 'الحفرة'],
];
const companionJokes = [
  'لماذا ذهبت النحلة إلى المدرسة؟ لتتعلم كيف تكتب العسل! 🍯',
  'ماذا قال الأرنب للجزرة؟ أنت أجمل ما أكلت اليوم! 🥕',
  'ما الحيوان الذي ينام وعيناه مفتوحتان؟ السمكة! 🐟',
];
const magicRiddles = [
  ['أنا أطير وأصنع العسل، من أنا؟', 'النحلة'],
  ['حيوان كبير له خرطوم طويل، من هو؟', 'الفيل'],
  ['أضيء في السماء ليلاً وأتغير شكلي، من أنا؟', 'القمر'],
  ['لي أربعة أرجل ولا أمشي، وعليّ تأكل الطعام، من أنا؟', 'الطاولة'],
  ['أعيش في البحر ولي زعانف، من أنا؟', 'السمكة'],
  ['أنا فاكهة صفراء طويلة يحبها القرد، من أنا؟', 'الموزة'],
  ['أنا ملك الغابة ولي شعر كثيف، من أنا؟', 'الأسد'],
  ['أنزل من السحاب وأسقي الأرض، من أنا؟', 'المطر'],
];

/// Every line the app can speak from built-in content, as {text, lang} (no name-specific text
/// except the hero's own). [packRiddles] and [packQuizPrompts] come from the JSON packs.
List<Map<String, String>> allSpoken({List<List<String>> packRiddles = const [], List<String> packQuizPrompts = const [], List<Map<String, String>> bankLines = const []}) {
  final out = <String, Map<String, String>>{};
  void add(String t, {String lang = 'ar'}) {
    final s = spokenText(t);
    if (s.isEmpty) return;
    out.putIfAbsent(spokenKey(s), () => {'key': spokenKey(s), 'text': s, 'lang': lang});
  }

  for (final t in [Say.welcome, Say.pairsDone, Say.champion, Say.oddPrompt, Say.orderPrompt, Say.howMany, Say.weeklyDone, Say.storyOffer]) {
    add(t);
  }
  for (final n in [Say.hello1, Say.hello2, Say.worry, Say.greet, Say.sad]) {
    add(n.shown('خالد'));
    add(n.boy);
    add(n.girl);
  }
  for (int i = 1; i <= 9; i++) {
    add(Say.pressNumber('$i'));
  }
  for (final l in ['أ', 'ب', 'ت', 'ث', 'ج', 'ح', 'د', 'ر', 'س', 'ش', 'ع', 'م', 'ن', 'ه', 'و']) {
    add(Say.pressLetter(l));
  }
  for (int p = 5; p <= 15; p++) {
    add(Say.surprise(p));
  }
  for (final g in games) {
    add('هيا نلعب ${g.title}!');
  }
  for (int l = 2; l <= 5; l++) {
    add(Say.levelUp(l));
  }
  for (final d in [3, 7, 14, 30, 1]) {
    add(Say.streakLine(d));
  }
  for (final t in [Say.bedtimeIntro, Say.bedtimeTimerSet, Say.goodnight, Say.colorIntro, Say.colorDone, Say.certCongrats]) {
    add(t);
  }
  for (final t in [Say.quranIntro, Say.quranPraise, Say.quranSurahDone, Say.quranPlanDone, Say.ramadanGreet, Say.eidGreet]) {
    add(t);
  }
  for (final b in bankLines) {
    add(b['text']!, lang: b['lang'] ?? 'ar');
  }
  add('عدّ معي. كم عددها؟');
  for (int a = 1; a <= 5; a++) {
    for (int b = 1; b <= 5; b++) {
      add('كم يساوي $a زائد $b');
    }
  }
  add('ما ناتج هذه المسألة');
  for (final t in ['ما اسم هذا اللون', 'ما اسم هذا الشكل', 'ما الشكل الذي يكمل النمط', 'ما الرقم التالي']) {
    add(t);
  }
  for (final s in stories) {
    final q = s.quiz;
    if (q == null) continue;
    final raw = q.rawPrompt;
    add(personalize(raw, name: 'خالد', female: false));
    if (raw.contains('{')) {
      add(personalize(raw, name: 'صديقنا', female: false));
      add(personalize(raw, name: 'صديقتنا', female: true));
    }
  }
  for (final raw in packQuizPrompts) {
    add(personalize(raw, name: 'خالد', female: false));
    if (raw.contains('{')) {
      add(personalize(raw, name: 'صديقنا', female: false));
      add(personalize(raw, name: 'صديقتنا', female: true));
    }
  }
  for (final r in [...companionRiddles, ...magicRiddles, ...packRiddles]) {
    add(r[0]);
  }
  for (final j in companionJokes) {
    add(j);
  }
  for (final t in [
    'انتهت محادثاتنا المجانية اليوم. نلتقي غداً! هل نلعب لعبة؟',
    'هذا الكلام ليس مناسباً لنا. هيا نتحدث عن شيء جميل: قصة أو لعبة؟',
    'أحسنت! إجابة صحيحة! 🌟',
    'هيا نلعب لعبة ممتعة! قل لي: لعبة.',
    'على الرحب والسعة! أنت صديق رائع.',
    'جميل! هل نسمع قصة أو نلعب؟',
    'فكرة رائعة! يمكنني أن أحكي لك قصة، أو أطرح لغزاً، أو نلعب لعبة. ماذا تختار؟',
  ]) {
    add(t);
  }
  return out.values.toList();
}
