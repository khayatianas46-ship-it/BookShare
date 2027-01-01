import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/loan_service.dart';
import '../services/moderation_service.dart';
import 'bound_provider.dart';

/// Données de l'espace bibliothécaire. Rien n'est chargé pour un simple
/// membre.
class AdminProvider extends BoundProvider {
  final LoanService loanService;
  final AuthService authService;
  final ModerationService moderationService;
  AdminProvider(this.loanService, this.authService, this.moderationService);

  List<Loan> loans = [];
  List<Reservation> reservations = [];
  List<Member> members = [];
  List<ModerationReport> reports = [];

  void bind(Member? member) {
    final staff = member?.isStaff ?? false;
    rebind('${member?.id}/$staff', () {
      if (!staff) return;
      listen(loanService.watchLoans(), (List<Loan> data) => loans = data);
      listen(
        loanService.watchReservations(),
        (List<Reservation> data) => reservations = data,
      );
      listen(
        authService.watchMembers(),
        (List<Member> data) => members = data,
      );
      listen(
        moderationService.watchReports(),
        (List<ModerationReport> data) => reports = data,
      );
    });
  }

  @override
  void reset() {
    loans = [];
    reservations = [];
    members = [];
    reports = [];
  }

  List<Loan> get requests => loans.where((l) => l.isRequested).toList();

  /// Prêts en cours : retours à valider d'abord, puis par échéance.
  List<Loan> get outLoans {
    final now = DateTime.now();
    int rank(Loan l) => l.status == 'retour_demande' ? 0 : 1;
    return loans.where((l) => l.isOut).toList()
      ..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0
            ? byRank
            : (a.dueAt ?? now).compareTo(b.dueAt ?? now);
      });
  }

  List<Reservation> get openReservations =>
      reservations.where((r) => r.isOpen).toList();
  List<Member> get pendingMembers =>
      members.where((m) => m.status == 'en_attente').toList();

  int get todoCount =>
      requests.length +
      outLoans.where((l) => l.status == 'retour_demande').length +
      pendingMembers.length +
      reports.length;

  Member? memberById(String id) {
    for (final member in members) {
      if (member.id == id) return member;
    }
    return null;
  }
}
