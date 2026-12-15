/// The 8 support types. Firestore stores the English [label] (same strings as
/// the Kotlin app) so existing web/admin clients keep working. The enum [name]
/// is the stable key used in the draft and in code.
enum SupportType {
  foodAndDrinks('Food & Drinks'),
  clothes('Clothes'),
  hygieneProducts('Hygiene Products'),
  wellnessEmotionalSupport('Wellness/Emotional Support'),
  medicalHelp('Medical Help/Doctor'),
  socialWorkerPsychiatrist('Social Worker/Psychiatrist'),
  legalLawyer('Lawyer/Legal'),
  other('Other');

  const SupportType(this.label);
  final String label;

  static SupportType? fromKey(String key) {
    for (final t in values) {
      if (t.name == key) return t;
    }
    return null;
  }
}
