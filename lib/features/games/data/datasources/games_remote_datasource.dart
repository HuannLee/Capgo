import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../../domain/entities/game_score.dart';

abstract class GamesRemoteDataSource {
  Future<List<GameScore>> fetchLeaderboard();
}

class GamesRemoteDataSourceImpl implements GamesRemoteDataSource {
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
}
