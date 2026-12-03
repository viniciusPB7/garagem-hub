import 'package:flutter/foundation.dart';
import '../../../core/models/veiculo_revisao.dart';
import '../../../core/state/view_state.dart';
import '../data/foto_veiculo_service.dart';
import '../data/garagem_repository.dart';

class GaragemViewModel extends ChangeNotifier {
  final GaragemRepository _repository;
  final FotoVeiculoService _fotoService;

  GaragemViewModel({
    GaragemRepository? repository,
    FotoVeiculoService? fotoService,
  })  : _repository = repository ?? GaragemRepository(),
        _fotoService = fotoService ?? FotoVeiculoService();

  GaragemUiState<List<VeiculoRevisao>> _estadoLista = GaragemUiState.loading();
  GaragemUiState<List<VeiculoRevisao>> get estadoLista => _estadoLista;

  String? _enderecoConsultado;
  String? get enderecoConsultado => _enderecoConsultado;

  bool _consultandoCep = false;
  bool get consultandoCep => _consultandoCep;

  String? _erroCep;
  String? get erroCep => _erroCep;

  bool _salvando = false;
  bool get salvando => _salvando;

  String? _ultimoUid;
  bool _ultimaSimulacaoFalha = false;

  Future<void> carregarItens(
    String uid, {
    bool simularFalhaRemota = false,
  }) async {
    _ultimoUid = uid;
    _ultimaSimulacaoFalha = simularFalhaRemota;

    _estadoLista = GaragemUiState.loading(
      previousData: _estadoLista.data,
      origin: _estadoLista.origin,
    );
    notifyListeners();

    try {
      final resultado = await _repository.listarPorUsuario(
        uid,
        simularFalhaRemota: simularFalhaRemota,
      );

      if (resultado.data.isEmpty) {
        _estadoLista = GaragemUiState.empty(
          origin: resultado.veioDoCache ? DataOrigin.cache : DataOrigin.remote,
          lastSyncedAt: resultado.atualizadoEm,
        );
      } else {
        _estadoLista = GaragemUiState.success(
          resultado.data,
          origin: resultado.veioDoCache ? DataOrigin.cache : DataOrigin.remote,
          lastSyncedAt: resultado.atualizadoEm,
          isOfflineFallback: resultado.veioDoCache,
        );
      }
    } catch (e) {
      _estadoLista = GaragemUiState.error(
        e.toString(),
        fallbackData: _estadoLista.data,
        origin: _estadoLista.origin,
        lastSyncedAt: _estadoLista.lastSyncedAt,
      );
    }

    notifyListeners();
  }

  Future<void> tentarNovamente() async {
    if (_ultimoUid == null) return;
    await carregarItens(
      _ultimoUid!,
      simularFalhaRemota: _ultimaSimulacaoFalha,
    );
  }

  Future<void> buscarEnderecoPorCep(String cep) async {
    _consultandoCep = true;
    _erroCep = null;
    notifyListeners();

    try {
      _enderecoConsultado = await _repository.consultarEnderecoPorCep(cep);
      _erroCep = null;
    } catch (e) {
      _enderecoConsultado = null;
      _erroCep = e.toString();
    } finally {
      _consultandoCep = false;
      notifyListeners();
    }
  }

  void limparConsultaCep() {
    _enderecoConsultado = null;
    _erroCep = null;
    notifyListeners();
  }

  Future<ResultadoSelecaoFoto> selecionarFoto() {
    return _fotoService.escolherFotoGaleria();
  }

  Future<bool> salvarNovo(VeiculoRevisao item) async {
    _salvando = true;
    notifyListeners();
    try {
      await _repository.criar(item);
      await carregarItens(item.ownerId);
      return true;
    } catch (_) {
      return false;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  Future<bool> atualizarItem(VeiculoRevisao item) async {
    _salvando = true;
    notifyListeners();
    try {
      await _repository.atualizar(item);
      await carregarItens(item.ownerId);
      return true;
    } catch (_) {
      return false;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  Future<bool> removerItem(VeiculoRevisao item) async {
    _salvando = true;
    notifyListeners();
    try {
      await _repository.remover(item.id);
      if (!item.semFoto) {
        await _fotoService.descartarFotoLocal(item.fotoPath);
      }
      await carregarItens(item.ownerId);
      return true;
    } catch (_) {
      return false;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  Future<void> limparSessaoLocal(String? uid) async {
    if (uid != null && uid.isNotEmpty) {
      await _repository.limparCache(uid);
    }
    _estadoLista = GaragemUiState.loading();
    _enderecoConsultado = null;
    _erroCep = null;
    notifyListeners();
  }
}
