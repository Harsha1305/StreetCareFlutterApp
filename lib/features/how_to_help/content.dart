/// How to Help: home banner content (domain + data in one small file).
library;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/app_config.dart';
import '../../core/firestore_parsing.dart';
import '../../core/result/result.dart';

/// page_content/banner_data[_es] (same fields as HomeViewModel.kt: header, sub_header, body).
class HomeBanner {
  const HomeBanner({required this.header, required this.subHeader, required this.body});
  final String header;
  final String subHeader;
  final String body;
}

abstract interface class ContentRepository {
  /// Null when the document is missing or its body is empty (the banner is hidden).
  Future<Result<HomeBanner?>> banner({required bool spanish});
}

class FirestoreContentDS {
  FirestoreContentDS(this._db);
  final FirebaseFirestore _db;

  Future<Map<String, dynamic>?> page(String docId) async =>
      (await _db.collection(AppConfig.pageContent).doc(docId).get()).data();
}

class ContentRepositoryImpl implements ContentRepository {
  ContentRepositoryImpl(this._ds);
  final FirestoreContentDS _ds;

  @override
  Future<Result<HomeBanner?>> banner({required bool spanish}) async {
    try {
      final d = await _ds.page(spanish ? 'banner_data_es' : 'banner_data');
      final body = asString(d?['body']);
      if (d == null || body.isEmpty) return const Success(null);
      return Success(HomeBanner(header: asString(d['header']), subHeader: asString(d['sub_header']), body: body));
    } catch (e) {
      return Failure(AppFailure(FailureKind.network, e.toString()));
    }
  }
}
