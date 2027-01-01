import '../utils/formatters.dart';

/// Rôles : 'membre', 'benevole', 'admin'.
/// Statuts : 'visiteur' (compte créé), 'en_attente' (adhésion demandée),
/// 'actif', 'suspendu', 'refuse'.
class Member {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String role;
  final String status;
  final String proofUrl;
  final List<String> favoriteGenres;
  final DateTime? createdAt;

  const Member({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.address = '',
    this.role = 'membre',
    this.status = 'visiteur',
    this.proofUrl = '',
    this.favoriteGenres = const [],
    this.createdAt,
  });

  factory Member.fromMap(String id, Map<String, dynamic> data) => Member(
        id: id,
        name: readString(data['name'], 'Membre'),
        email: readString(data['email']),
        phone: readString(data['phone']),
        address: readString(data['address']),
        role: readString(data['role'], 'membre'),
        status: readString(data['status'], 'visiteur'),
        proofUrl: readString(data['proofUrl']),
        favoriteGenres: readStrings(data['favoriteGenres']),
        createdAt: readDate(data['createdAt']),
      );

  bool get isSuspended => status == 'suspendu';
  bool get isAdmin => role == 'admin' && !isSuspended;
  bool get isStaff => (role == 'benevole' || role == 'admin') && !isSuspended;

  /// Peut emprunter, réserver, donner un avis et s'inscrire aux événements.
  bool get isActive => isStaff || status == 'actif';

  bool get canApply => !isStaff && (status == 'visiteur' || status == 'refuse');

  String get qrCode => 'bookshare:member:$id';

  String get roleLabel {
    if (role == 'admin') return 'Bibliothécaire';
    if (role == 'benevole') return 'Bénévole';
    return status == 'actif' ? 'Membre' : 'Visiteur';
  }

  String get statusLabel {
    switch (status) {
      case 'actif':
        return 'Actif';
      case 'en_attente':
        return 'En attente';
      case 'suspendu':
        return 'Suspendu';
      case 'refuse':
        return 'Refusé';
      default:
        return isStaff ? 'Actif' : 'Visiteur';
    }
  }
}
