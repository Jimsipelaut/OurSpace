/// Nama koleksi Firestore terpusat.
///
/// Satu sumber kebenaran untuk string koleksi agar typo tidak menjadi bug
/// senyap. Nilai string-nya adalah identifier database yang sudah berjalan
/// dan TIDAK boleh diganti tanpa migrasi data.
class FirestoreCollections {
  FirestoreCollections._();

  static const users = 'users';
  static const couples = 'couples';
  static const invites = 'invites';
  static const moments = 'moments';
  static const reactions = 'reactions';
  static const importantDates = 'importantDates';
}
