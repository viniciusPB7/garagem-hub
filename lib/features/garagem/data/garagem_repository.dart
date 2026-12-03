import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/veiculo_revisao.dart';
import '../../oficina/data/via_cep_service.dart';
import 'garagem_cache_service.dart';

class RepositorioResultado<T> {
  final T data;
  final bool veioDoCache;
  final DateTime? atualizadoEm;

  const RepositorioResultado({
    required this.data,
    required this.veioDoCache,
    this.atualizadoEm,
  });
}

class GaragemRepository {
  final FirebaseFirestore _firestore;
  final GaragemCacheService _cache;
  final ViaCepService _viaCepService;

  GaragemRepository({
    FirebaseFirestore? firestore,
    GaragemCacheService? cache,
    ViaCepService? viaCepService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _cache = cache ?? GaragemCacheService(),
        _viaCepService = viaCepService ?? ViaCepService();

  get _colecao => _firestore.collection('veiculos_revisoes');

  Future<String> consultarEnderecoPorCep(String cep) {
    return _viaCepService.buscarEnderecoPorCep(cep);
  }

  Future<RepositorioResultado<List<VeiculoRevisao>>> listarPorUsuario(
    String uid, {
    bool simularFalhaRemota = false,
  }) async {
    try {
      if (simularFalhaRemota) {
        throw const ServicoFalhaException('Falha simulada de conexao remota.');
      }

      final snapshot = await _colecao
          .where('ownerId', isEqualTo: uid)
          .get()
          .timeout(const Duration(seconds: 8));

      final List<VeiculoRevisao> itens = [];
      for (final doc in snapshot.docs) {
        final raw = doc.data();
        final map =
            raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
        itens.add(VeiculoRevisao.fromMap(doc.id.toString(), map));
      }
      itens.sort((a, b) => b.atualizadoEm.compareTo(a.atualizadoEm));

      await _cache.salvarCache(uid, itens);

      return RepositorioResultado(
        data: itens,
        veioDoCache: false,
        atualizadoEm: DateTime.now(),
      );
    } catch (_) {
      final cached = await _cache.lerCache(uid);
      if (cached.temDados) {
        return RepositorioResultado(
          data: cached.itens,
          veioDoCache: true,
          atualizadoEm: cached.salvoEm,
        );
      }
      throw const ServicoFalhaException(
        'Sem conexao com o servidor e sem dados salvos em cache.',
      );
    }
  }

  Future<void> criar(VeiculoRevisao item) async {
    final docRef = _colecao.doc();
    final novo =
        item.copyWith(id: docRef.id.toString(), atualizadoEm: DateTime.now());
    await docRef.set(novo.toMap());
  }

  Future<void> atualizar(VeiculoRevisao item) async {
    final atualizado = item.copyWith(atualizadoEm: DateTime.now());
    await _colecao.doc(item.id).update(atualizado.toMap());
  }

  Future<void> remover(String id) async {
    await _colecao.doc(id).delete();
  }

  Future<void> limparCache(String uid) async {
    await _cache.limparCacheUsuario(uid);
  }
}
