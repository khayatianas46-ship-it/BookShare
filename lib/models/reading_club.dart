import '../utils/formatters.dart';

/// Club de lecture : un groupe de membres et sa liste de livres.
class ReadingClub {
  static const int maxBooks = 50;

  final String id;
  final String name;
  final String description;
  final String ownerId;
  final String ownerName;
  final List<String> memberIds;
  final List<String> bookIds;

  const ReadingClub({
    this.id = '',
    required this.name,
    this.description = '',
    required this.ownerId,
    this.ownerName = '',
    this.memberIds = const [],
    this.bookIds = const [],
  });

  factory ReadingClub.fromMap(String id, Map<String, dynamic> data) =>
      ReadingClub(
        id: id,
        name: readString(data['name'], 'Club'),
        description: readString(data['description']),
        ownerId: readString(data['ownerId']),
        ownerName: readString(data['ownerName'], 'Membre'),
        memberIds: readStrings(data['memberIds']),
        bookIds: readStrings(data['bookIds']),
      );

  bool hasMember(String uid) => memberIds.contains(uid);
  bool isOwner(String uid) => ownerId == uid;
  bool get isFull => bookIds.length >= maxBooks;
}
