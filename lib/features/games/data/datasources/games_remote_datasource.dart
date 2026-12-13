import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../../domain/entities/game_score.dart';

abstract class GamesRemoteDataSource {
  Future<List<GameScore>> fetchLeaderboard();
  Future<void> upsertScore(GameScore score);
}

class GamesRemoteDataSourceImpl implements GamesRemoteDataSource {
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isUuid(String id) => _uuidRegex.hasMatch(id);

  @override
  Future<List<GameScore>> fetchLeaderboard() async {
    if (!EnvConfig.isSupabaseConfigured) return const [];
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) return const [];
      final rows = await client
          .from('game_scores')
          .select()
          .order('updated_at', ascending: false)
          .limit(100);

      return (rows as List<dynamic>).map((raw) {
        final r = raw as Map<String, dynamic>;
        return GameScore(
          id: r['id'] as String,
          userId: r['user_id'] as String,
          playerName: r['player_name'] as String? ?? 'Sinh viên CapGo',
          gameType: GameType.fromStorage(r['game_type']),
          modeOrSize: r['mode_or_size'] as String? ?? '3x3',
          durationSeconds: (r['duration_seconds'] as num? ?? 0).toInt(),
          movesCount: (r['moves_count'] as num? ?? 0).toInt(),
          score: (r['score'] as num? ?? 0).toInt(),
          won: r['won'] as bool? ?? true,
          updatedAt: DateTime.parse(r['updated_at'] as String).toLocal(),
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> upsertScore(GameScore score) async {
    if (!EnvConfig.isSupabaseConfigured || !_isUuid(score.userId)) return;
    final client = Supabase.instance.client;
    if (client.auth.currentUser == null) return;
    await client.from('game_scores').upsert({
      'id': score.id,
      'user_id': score.userId,
      'player_name': score.playerName,
      'game_type': score.gameType.storageValue,
      'mode_or_size': score.modeOrSize,
      'duration_seconds': score.durationSeconds,
      'moves_count': score.movesCount,
      'score': score.score,
      'won': score.won,
      'updated_at': score.updatedAt.toUtc().toIso8601String(),
    });
  }
}
