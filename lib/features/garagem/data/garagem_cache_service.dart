import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/veiculo_revisao.dart';

class CacheSnapshot {
  final List<VeiculoRevisao> itens;
  final DateTime? salvoEm;

  const CacheSnapshot({
    required this.itens,
    required this.salvoEm,
  });

  bool get temDados => itens.isNotEmpty;
}

class GaragemCacheService {
  static const _prefixItens = 'garagem_hub_cache_itens_';
  static const _prefixTimestamp = 'garagem_hub_cache_ts_';

  Future<void> salvarCache(String uid, List<VeiculoRevisao> itens) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      itens.map((item) => {'id': item.id, ...item.toMap()}).toList(),
    );
    final agora = DateTime.now();
    await prefs.setString('$_prefixItens$uid', encoded);
    await prefs.setString('$_prefixTimestamp$uid', agora.toIso8601String());
  }

  Future<CacheSnapshot> lerCache(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString('$_prefixItens$uid');
    final rawTs = prefs.getString('$_prefixTimestamp$uid');

    if (rawJson == null || rawJson.isEmpty) {
      return const CacheSnapshot(itens: [], salvoEm: null);
    }

    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      return const CacheSnapshot(itens: [], salvoEm: null);
    }

    final List<VeiculoRevisao> itens = [];
    for (final entry in decoded) {
      if (entry is Map) {
        final map = Map<String, dynamic>.from(entry);
        final id = (map['id'] ?? '').toString();
        final veiculo = VeiculoRevisao.fromMap(id, map);
        if (veiculo.ownerId == uid) {
          itens.add(veiculo);
        }
      }
    }

    final salvoEm = rawTs != null ? DateTime.tryParse(rawTs) : null;
    return CacheSnapshot(itens: itens, salvoEm: salvoEm);
  }

  Future<void> limparCacheUsuario(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefixItens$uid');
    await prefs.remove('$_prefixTimestamp$uid');
  }
}
