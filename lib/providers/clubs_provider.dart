import '../models/models.dart';
import '../services/club_service.dart';
import 'bound_provider.dart';

class ClubsProvider extends BoundProvider {
  final ClubService service;
  ClubsProvider(this.service);

  List<ReadingClub> clubs = [];
  bool loading = true;

  void bind(Member? member) {
    rebind('${member?.id}', () {
      if (member == null) return;
      listen(service.watchClubs(), (List<ReadingClub> data) {
        clubs = data;
        loading = false;
      });
    });
  }

  @override
  void reset() {
    clubs = [];
    loading = true;
  }

  ReadingClub? byId(String id) {
    for (final club in clubs) {
      if (club.id == id) return club;
    }
    return null;
  }
}
