import '../utils/formatters.dart';

class Review {
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  const Review({
    required this.userId,
    required this.userName,
    required this.rating,
    this.comment = '',
    this.createdAt,
  });

  factory Review.fromMap(String id, Map<String, dynamic> data) => Review(
        userId: id,
        userName: readString(data['userName'], 'Membre'),
        rating: readInt(data['rating']),
        comment: readString(data['comment']),
        createdAt: readDate(data['createdAt']),
      );
}

double averageRating(List<Review> reviews) => reviews.isEmpty
    ? 0
    : reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length;

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.type = 'info',
    this.read = false,
    this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) =>
      AppNotification(
        id: id,
        title: readString(data['title']),
        body: readString(data['body']),
        type: readString(data['type'], 'info'),
        read: data['read'] == true,
        createdAt: readDate(data['createdAt']),
      );
}

class LibraryDocument {
  final String id;
  final String title;
  final String url;
  final String storagePath;
  final DateTime? createdAt;

  const LibraryDocument({
    required this.id,
    required this.title,
    required this.url,
    this.storagePath = '',
    this.createdAt,
  });

  factory LibraryDocument.fromMap(String id, Map<String, dynamic> data) =>
      LibraryDocument(
        id: id,
        title: readString(data['title'], 'Document'),
        url: readString(data['url']),
        storagePath: readString(data['storagePath']),
        createdAt: readDate(data['createdAt']),
      );
}

/// Signalement : livre endommagé, message ou avis à modérer.
class ModerationReport {
  final String id;

  /// 'livre', 'message' ou 'avis'.
  final String type;

  /// Chemin Firestore du contenu signalé.
  final String targetPath;
  final String subject;
  final String details;
  final String reporterName;
  final DateTime? createdAt;

  const ModerationReport({
    required this.id,
    required this.type,
    required this.targetPath,
    required this.subject,
    required this.details,
    required this.reporterName,
    this.createdAt,
  });

  factory ModerationReport.fromMap(String id, Map<String, dynamic> data) =>
      ModerationReport(
        id: id,
        type: readString(data['type']),
        targetPath: readString(data['targetPath']),
        subject: readString(data['subject']),
        details: readString(data['details']),
        reporterName: readString(data['reporterName'], 'Membre'),
        createdAt: readDate(data['createdAt']),
      );

  bool get canDeleteTarget => type != 'livre';
}
