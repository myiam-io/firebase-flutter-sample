import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myiam_firebase_flutter_sdk/myiam_firebase_flutter_sdk.dart';
import 'package:myiam_flutter_sdk/myiam_flutter_sdk.dart';

import 'profile_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(firebaseAuthProvider);

    ref.listen(firebaseAuthProvider, (_, next) {
      if (next is FirebaseAuthUnauthenticated) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });

    if (authState is! FirebaseAuthAuthenticated) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('대시보드'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LogoutScreen()),
              );
            },
            icon: const Icon(Icons.logout),
            label: const Text('로그아웃'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MyiamAuthCard(authState: authState),
          const SizedBox(height: 8),
          _FirebaseStatusCard(authState: authState),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: authState.firebaseConnected
                ? () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    )
                : null,
            icon: const Icon(Icons.note_alt),
            label: const Text('Firestore 메모장'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await ref.read(firebaseAuthProvider.notifier).refreshToken();
                messenger.showSnackBar(
                  const SnackBar(content: Text('토큰이 갱신되었습니다')),
                );
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('토큰 갱신 실패: $e')),
                );
              }
            },
            icon: const Icon(Icons.refresh),
            label: const Text('토큰 갱신'),
          ),
        ],
      ),
    );
  }
}

class _MyiamAuthCard extends StatelessWidget {
  final FirebaseAuthAuthenticated authState;
  const _MyiamAuthCard({required this.authState});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.verified_user, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text('MyIAM 인증', style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 12),
            Text('사용자: ${authState.myiamUser.username}'),
            Text('UID: ${authState.myiamUser.uid}'),
            if (authState.myiamTokens.expiresIn != null)
              Text('토큰 만료: ${authState.myiamTokens.expiresIn}초 후'),
          ],
        ),
      ),
    );
  }
}

class _FirebaseStatusCard extends StatelessWidget {
  final FirebaseAuthAuthenticated authState;
  const _FirebaseStatusCard({required this.authState});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(
                authState.firebaseConnected ? Icons.cloud_done : Icons.cloud_off,
                color: authState.firebaseConnected ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 8),
              Text('Firebase 연결', style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 12),
            Text(authState.firebaseConnected
                ? 'Firebase에 연결됨 — Firestore 사용 가능'
                : 'Firebase에 연결되지 않음'),
            if (authState.firebaseError != null) ...[
              const SizedBox(height: 8),
              Text(
                authState.firebaseError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
