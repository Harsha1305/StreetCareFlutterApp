import '../../auth/domain/app_user.dart';

enum LogSource { interactionLog, visitLogWebProd, visitLogBookNew, visitLogBook }

/// One card on the public list or in My Logs.
/// Never carries contact details of the volunteer or of the people helped.
class PublicLogCard {
  const PublicLogCard({
    required this.id,
    required this.source,
    required this.authorId,
    required this.date,
    this.authorName = 'StreetCare volunteer',
    this.authorRole = UserRole.accountHolder,
    this.city = '',
    this.state = '',
    this.peopleHelped = 0,
    this.itemsDonated = 0,
    this.tags = const [],
    this.isFlagged = false,
    this.status = '',
    this.isPublic = true,
  });

  final String id;
  final LogSource source;
  final String authorId;
  final DateTime? date;
  final String authorName;
  final UserRole authorRole;
  final String city;
  final String state;
  final int peopleHelped;
  final int itemsDonated;
  final List<String> tags;
  final bool isFlagged;
  final String status;
  final bool isPublic;

  String get place => [city, state].where((s) => s.isNotEmpty).join(', ');

  /// Sort order for every log list: newest first, undated logs last.
  static int newestFirst(PublicLogCard a, PublicLogCard b) =>
      (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0));

  PublicLogCard withAuthor(PublicProfile? p) => p == null
      ? this
      : PublicLogCard(
          id: id,
          source: source,
          authorId: authorId,
          date: date,
          authorName: p.name,
          authorRole: p.role,
          city: city,
          state: state,
          peopleHelped: peopleHelped,
          itemsDonated: itemsDonated,
          tags: tags,
          isFlagged: isFlagged,
          status: status,
          isPublic: isPublic,
        );

  bool matches(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return authorName.toLowerCase().contains(q) ||
        place.toLowerCase().contains(q) ||
        tags.any((t) => t.toLowerCase().contains(q));
  }
}

class ImpactStats {
  const ImpactStats({this.peopleHelped = 0, this.totalOutreaches = 0, this.itemsDonated = 0});
  final int peopleHelped;
  final int totalOutreaches;
  final int itemsDonated;
}

class PagedResult<T> {
  const PagedResult(this.items, {this.cursor, this.hasMore = false});
  final List<T> items;
  final Object? cursor;
  final bool hasMore;
}
