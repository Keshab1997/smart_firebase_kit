import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

abstract class FirestoreUserStore {
  Future<void> upsertDocuments({
    required String uid,
    required String subcollection,
    required Map<String, Map<String, dynamic>> documentsById,
  });

  Future<Map<String, Map<String, dynamic>>> fetchDocuments({
    required String uid,
    required String subcollection,
    String? updatedAfterIsoUtc,
  });

  Future<void> wipeUserSubcollections({
    required String uid,
    required List<String> subcollections,
  });
}

class LiveCloudFirestoreStore implements FirestoreUserStore {
  static const int _kMaxBatchOps = 450;
  final FirebaseFirestore _firestore;
  final String rootUsersCollection;

  LiveCloudFirestoreStore({
    FirebaseFirestore? firestore,
    this.rootUsersCollection = 'users',
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(
    String uid,
    String subcollection,
  ) =>
      _firestore
          .collection(rootUsersCollection)
          .doc(uid)
          .collection(subcollection);

  @override
  Future<void> upsertDocuments({
    required String uid,
    required String subcollection,
    required Map<String, Map<String, dynamic>> documentsById,
  }) async {
    final entries = documentsById.entries.toList(growable: false);
    final colRef = _col(uid, subcollection);
    for (var i = 0; i < entries.length; i += _kMaxBatchOps) {
      final end = math.min(i + _kMaxBatchOps, entries.length);
      final batch = _firestore.batch();
      for (var j = i; j < end; j++) {
        final item = entries[j];
        batch.set(colRef.doc(item.key), item.value, SetOptions(merge: true));
      }
      await batch.commit();
    }
  }

  @override
  Future<Map<String, Map<String, dynamic>>> fetchDocuments({
    required String uid,
    required String subcollection,
    String? updatedAfterIsoUtc,
  }) async {
    Query<Map<String, dynamic>> query = _col(uid, subcollection);
    if (updatedAfterIsoUtc != null && updatedAfterIsoUtc.isNotEmpty) {
      query = query.where('updatedAtUtc', isGreaterThan: updatedAfterIsoUtc);
    }
    final snap = await query.get();
    return <String, Map<String, dynamic>>{
      for (final doc in snap.docs) doc.id: doc.data(),
    };
  }

  @override
  Future<void> wipeUserSubcollections({
    required String uid,
    required List<String> subcollections,
  }) async {
    for (final sub in subcollections) {
      final snap = await _col(uid, sub).get();
      final docs = snap.docs;
      for (var i = 0; i < docs.length; i += _kMaxBatchOps) {
        final end = math.min(i + _kMaxBatchOps, docs.length);
        final batch = _firestore.batch();
        for (var j = i; j < end; j++) {
          batch.delete(docs[j].reference);
        }
        await batch.commit();
      }
    }
    await _firestore.collection(rootUsersCollection).doc(uid).delete();
  }
}

class InMemoryFirestoreUserStore implements FirestoreUserStore {
  final Map<String, Map<String, Map<String, dynamic>>> _tree =
      <String, Map<String, Map<String, dynamic>>>{};

  String _bucketKey(String uid, String sub) => '$uid/$sub';

  @override
  Future<void> upsertDocuments({
    required String uid,
    required String subcollection,
    required Map<String, Map<String, dynamic>> documentsById,
  }) async {
    final bucket = _tree.putIfAbsent(
      _bucketKey(uid, subcollection),
      () => <String, Map<String, dynamic>>{},
    );
    for (final e in documentsById.entries) {
      bucket[e.key] = Map<String, dynamic>.from(e.value);
    }
  }

  @override
  Future<Map<String, Map<String, dynamic>>> fetchDocuments({
    required String uid,
    required String subcollection,
    String? updatedAfterIsoUtc,
  }) async {
    final bucket = _tree[_bucketKey(uid, subcollection)] ??
        const <String, Map<String, dynamic>>{};
    if (updatedAfterIsoUtc == null) {
      return Map<String, Map<String, dynamic>>.from(bucket);
    }
    return <String, Map<String, dynamic>>{
      for (final e in bucket.entries)
        if ((e.value['updatedAtUtc'] as String? ?? '')
                .compareTo(updatedAfterIsoUtc) >
            0)
          e.key: e.value,
    };
  }

  @override
  Future<void> wipeUserSubcollections({
    required String uid,
    required List<String> subcollections,
  }) async {
    for (final sub in subcollections) {
      _tree.remove(_bucketKey(uid, sub));
    }
  }
}
