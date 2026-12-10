import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/core/network/network_info.dart';
import 'package:capgo/core/sync/sync_engine.dart';
import 'package:capgo/features/chat/data/datasources/chat_local_datasource.dart';
import 'package:capgo/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:capgo/features/chat/data/models/chat_models.dart';
import 'package:capgo/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:capgo/features/chat/domain/entities/chat_entities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockChatLocalDataSource extends Mock implements ChatLocalDataSource {}

class MockChatRemoteDataSource extends Mock implements ChatRemoteDataSource {}

class MockSyncEngine extends Mock implements SyncEngine {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late MockChatLocalDataSource mockLocal;
  late MockChatRemoteDataSource mockRemote;
  late MockSyncEngine mockSyncEngine;
  late MockNetworkInfo mockNetworkInfo;

  setUp(() {
    mockLocal = MockChatLocalDataSource();
    mockRemote = MockChatRemoteDataSource();
    mockSyncEngine = MockSyncEngine();
    mockNetworkInfo = MockNetworkInfo();

    when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
    when(() => mockLocal.seedChatDataIfEmpty(any(), any()))
        .thenAnswer((_) async {});
    when(() => mockLocal.getConversations(filter: any(named: 'filter')))
        .thenAnswer((_) async => const []);
    when(() => mockLocal.replacePeers(any())).thenAnswer((_) async {});
    when(() => mockLocal.getPeers()).thenAnswer((_) async => const []);
  });

  test(
      '1. Tài khoản thật mới tạo KHÔNG bị seed bạn bè/nhóm chat mẫu và lấy danh sách thật từ Supabase',
      () async {
    final repo = ChatRepositoryImpl(
      local: mockLocal,
      syncEngine: mockSyncEngine,
      remote: mockRemote,
      networkInfo: mockNetworkInfo,
      isDemoOverride: false,
    );

    const realPeer = FriendPeerModel(
      id: 'rel-1',
      peerId: '22222222-2222-4000-8000-000000000002',
      fullName: 'Bạn Học Thật',
      username: 'banhocthat',
      className: '23GITB',
      major: 'CNTT',
      status: 'suggested',
      direction: 'none',
    );

    when(() => mockRemote.fetchConversations(any()))
        .thenAnswer((_) async => const []);
    when(() => mockRemote.fetchDiscoverablePeersAndFriendships(any()))
        .thenAnswer((_) async => const [realPeer]);

    final convRes = await repo.getConversations();
    final peersRes = await repo.getFriendsAndPeers();

    expect(convRes.isRight(), isTrue);
    expect(convRes.getOrElse((_) => const []), isEmpty);
    expect(peersRes.getOrElse((_) => const []), const [realPeer]);
    verifyNever(() => mockLocal.seedChatDataIfEmpty(any(), any()));
    verify(() => mockLocal.replacePeers(const [realPeer])).called(1);
  });

  test('2. Tài khoản Demo VKU vẫn được seed dữ liệu chat & bạn bè mẫu',
      () async {
    final repo = ChatRepositoryImpl(
      local: mockLocal,
      syncEngine: mockSyncEngine,
      remote: mockRemote,
      networkInfo: mockNetworkInfo,
      isDemoOverride: true,
    );

    await repo.getConversations();
    await repo.getFriendsAndPeers();

    verify(() => mockLocal.seedChatDataIfEmpty(any(), any())).called(2);
  });
}
