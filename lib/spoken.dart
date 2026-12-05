import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'persona.dart';

final _emoji = RegExp('[\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]', unicode: true);

/// The text as it is recorded: no emoji, single spaces.
String spokenText(String t) => t.replaceAll(_emoji, '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Clip file name (without .mp3) for a spoken line. Same text, same clip, everywhere in the app.
String spokenKey(String t) => 'v_${sha1.convert(utf8.encode(spokenText(t))).toString().substring(0, 10)}';

/// A line that names the child. [named] has {n}; the clip says the hero's name only for the hero,
/// everyone else hears the neutral boy or girl form.
class NameLine {
  final String named, boy, girl;
  const NameLine(this.named, this.boy, this.girl);
  String shown(String name) => named.replaceAll('{n}', name);
  String clipText() => Persona.isDefaultHero ? shown('خالد') : (Persona.female ? girl : boy);
}

class Say {
  static const welcome = 'مرحباً بكم في عالم لولي';
  static const pairsDone = 'أحسنت! وجدت كل الأزواج';
  static const champion = 'أحسنت! أنت بطل';
  static const oddPrompt = 'اكتشف الصورة المختلفة';
  static const orderPrompt = 'رتّب الأحداث من الأول إلى الأخير';
  static const howMany = 'كم عددها؟';
  static const weeklyDone = 'أحسنت! حصلت على عشرين نجمة';
  static const storyOffer = 'عندي لك قصة جميلة! اضغط على الزر لنقرأها!';
  static String pressNumber(String n) => 'اضغط على الرقم $n';
  static String pressLetter(String l) => 'اضغط على حرف $l';
  static String surprise(int p) => 'مفاجأة! حصلت على $p نجمة';
  static String streakLine(int days) {
    switch (days) {
      case 3: return 'رائع! ثلاثة أيام متتالية من اللعب والتعلم! حصلت على ملصق النجمة';
      case 7: return 'أسبوع كامل! سبعة أيام متتالية! حصلت على ملصق الميدالية';
      case 14: return 'أسبوعان كاملان! أنت مثابر رائع! حصلت على ملصق الماسة';
      case 30: return 'ثلاثون يوماً متتالية! أنت بطل حقيقي! حصلت على ملصق التاج';
      default: return 'يوم جديد من التعلم! سلسلة أيامك تكبر';
    }
  }
  static const bedtimeIntro = 'هدأ كل شيء. لنسمع قصة هادئة قبل النوم';
  static const bedtimeTimerSet = 'حسناً، سأبقى معك حتى ينتهي الوقت';
  static const goodnight = 'انتهى وقت القصص. تصبح على خير. أحلاماً سعيدة';
  static const colorIntro = 'اختر صورة ولونها بأجمل الألوان';
  static const colorDone = 'ما أجمل لوحتك! أنت فنان رائع';
  static const certCongrats = 'مبروك! شهادة جديدة تستحقها بجدارة';
  static const quranIntro = 'هيا نقرأ من القرآن الكريم آيات جميلة';
  static const quranPraise = 'ما شاء الله! آية جديدة في رصيد حفظك';
  static const quranSurahDone = 'ما شاء الله! أتممت حفظ سورة كاملة! أنت رائع';
  static const quranPlanDone = 'ما شاء الله! أتممت كل السور! اسأل والديك عن جائزتك';
  static const ramadanGreet = 'رمضان كريم! أهلاً بشهر الخير';
  static const eidGreet = 'عيد مبارك! كل عام وأنت بخير';
  static String levelUp(int l) {
    switch (l) {
      case 2: return 'رائع! وصلت إلى المستوى الثاني. الأسئلة أصعب قليلاً الآن';
      case 3: return 'ممتاز! وصلت إلى المستوى الثالث. أنت تتقدم بسرعة';
      case 4: return 'مذهل! وصلت إلى المستوى الرابع. تحدٍّ جديد ينتظرك';
      case 5: return 'أنت بطل حقيقي! وصلت إلى المستوى الخامس، أصعب مستوى';
      default: return 'أحسنت! وصلت إلى مستوى جديد';
    }
  }
  static const hello1 = NameLine('مرحباً {n}! أنا لولي. هيا نلعب معاً!', 'مرحباً يا بطل! أنا لولي. هيا نلعب معاً!', 'مرحباً يا بطلة! أنا لولي. هيا نلعب معاً!');
  static const hello2 = NameLine('أهلاً {n}! أنا لولي. ماذا نفعل اليوم؟', 'أهلاً يا بطل! أنا لولي. ماذا نفعل اليوم؟', 'أهلاً يا بطلة! أنا لولي. ماذا نفعل اليوم؟');
  static const worry = NameLine('أنا هنا معك يا {n}. من الجيد أن تخبر أمك أو أباك بما تشعر به، فهم يحبونك كثيراً. 💛', 'أنا هنا معك يا بطل. من الجيد أن تخبر أمك أو أباك بما تشعر به، فهم يحبونك كثيراً.', 'أنا هنا معك يا بطلة. من الجيد أن تخبري أمك أو أباك بما تشعرين به، فهم يحبونك كثيراً.');
  static const greet = NameLine('أهلاً بك يا {n}! كيف حالك اليوم؟', 'أهلاً بك يا بطل! كيف حالك اليوم؟', 'أهلاً بك يا بطلة! كيف حالك اليوم؟');
  static const sad = NameLine('لا تحزن يا {n}. هل تريد نكتة أو قصة؟', 'لا تحزن يا بطل. هل تريد نكتة أو قصة؟', 'لا تحزني يا بطلة. هل تريدين نكتة أو قصة؟');
}
