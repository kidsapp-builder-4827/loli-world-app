/// Personalization of story text. Raw text may contain:
///   {n}       the child's name
///   {a|b}     a for a boy, b for a girl (either side may be empty)
class Persona {
  static String name = 'خالد';
  static bool female = false;
  static void use(String childName, String gender) {
    name = childName.trim().isEmpty ? 'خالد' : childName.trim();
    female = gender == 'f';
  }

  static String get key => name.replaceAll(RegExp(r'\s+'), '');
  static bool get isDefaultHero => !female && key == 'خالد';
}

final _gender = RegExp(r'\{([^{}|]*)\|([^{}|]*)\}');

String personalize(String t, {String? name, bool? female}) {
  if (!t.contains('{')) return t;
  final f = female ?? Persona.female;
  return t.replaceAllMapped(_gender, (m) => f ? m.group(2)! : m.group(1)!).replaceAll('{n}', name ?? Persona.name);
}
