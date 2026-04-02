import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myiam_firebase_flutter_sdk/myiam_firebase_flutter_sdk.dart';

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

/// 현재 사용자의 Firestore 문서 참조.
/// Firebase 미연결 시 null.
final userDocProvider = Provider<DocumentReference<Map<String, dynamic>>?>(
  (ref) {
    final authState = ref.watch(firebaseAuthProvider);
    if (authState is! FirebaseAuthAuthenticated || !authState.firebaseConnected) {
      return null;
    }
    return ref.watch(firestoreProvider).collection('users').doc(authState.myiamUser.uid);
  },
);

/// 사용자 메모 목록 (실시간 스트림).
final userNotesProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final userDoc = ref.watch(userDocProvider);
  if (userDoc == null) return const Stream.empty();

  return userDoc
      .collection('notes')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
});
