import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/models/veiculo_revisao.dart';
import '../../../core/state/view_state.dart';
import '../viewmodel/garagem_viewmodel.dart';
import 'form_veiculo_page.dart';

class GaragemHomePage extends StatefulWidget {
  final User user;
  final GaragemViewModel viewModel;
  final FirebaseAuth? auth;

  const GaragemHomePage({
    super.key,
    required this.user,
    required this.viewModel,
    this.auth,
  });

  @override
  State<GaragemHomePage> createState() => _GaragemHomePageState();
}

class _GaragemHomePageState extends State<GaragemHomePage> {
  bool _simularOffline = false;

  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.viewModel.carregarItens(
        widget.user.uid,
        simularFalhaRemota: _simularOffline,
      );
    });
  }

  void _onStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onStateChanged);
    super.dispose();
  }

  Future<void> _abrirFormulario({VeiculoRevisao? item}) async {
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormVeiculoPage(
          uid: widget.user.uid,
          viewModel: widget.viewModel,
          itemExistente: item,
        ),
      ),
    );

    if (salvou == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            item == null
                ? 'Registro criado com sucesso.'
                : 'Registro atualizado com sucesso.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmarExclusao(VeiculoRevisao item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir registro'),
        content: Text('Deseja remover "${item.modelo}" (${item.placa})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final ok = await widget.viewModel.removerItem(item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Registro removido.' : 'Falha ao remover registro.',
          ),
        ),
      );
    }
  }

  Future<void> _sair() async {
    await widget.viewModel.limparSessaoLocal(widget.user.uid);
    await _auth.signOut();
  }

  String _formatarDataHora(DateTime? dt) {
    if (dt == null) return 'horario nao informado';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y as $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final estado = widget.viewModel.estadoLista;
    final origemTexto = estado.origin == DataOrigin.cache ||
            estado.isOfflineFallback
        ? 'Origem: Cache local (modo offline) • Ultima sincronizacao: ${_formatarDataHora(estado.lastSyncedAt)}'
        : 'Origem: Remoto (Firestore) • Sincronizado: ${_formatarDataHora(estado.lastSyncedAt)}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('GaragemHub'),
        actions: [
          IconButton(
            key: const Key('botao_toggle_offline'),
            tooltip: 'Alternar simulacao offline',
            icon: Icon(_simularOffline ? Icons.cloud_off : Icons.cloud_done),
            onPressed: () async {
              setState(() {
                _simularOffline = !_simularOffline;
              });
              await widget.viewModel.carregarItens(
                widget.user.uid,
                simularFalhaRemota: _simularOffline,
              );
            },
          ),
          IconButton(
            key: const Key('botao_atualizar_lista'),
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () => widget.viewModel.carregarItens(
              widget.user.uid,
              simularFalhaRemota: _simularOffline,
            ),
          ),
          IconButton(
            key: const Key('botao_logout'),
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: _sair,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('fab_novo_veiculo'),
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Novo'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color:
                (estado.origin == DataOrigin.cache || estado.isOfflineFallback)
                    ? Theme.of(context).colorScheme.tertiaryContainer
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Text(
              origemTexto,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: _construirCorpo(estado)),
        ],
      ),
    );
  }

  Widget _construirCorpo(GaragemUiState<List<VeiculoRevisao>> estado) {
    switch (estado.status) {
      case TelaStatus.loading:
        return const Center(
          key: Key('estado_loading'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Carregando veiculos e revisoes...'),
            ],
          ),
        );

      case TelaStatus.error:
        return Center(
          key: Key('estado_error'),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  estado.errorMessage ?? 'Ocorreu um erro ao carregar.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('botao_retry'),
                  onPressed: widget.viewModel.tentarNovamente,
                  icon: const Icon(Icons.replay),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        );

      case TelaStatus.empty:
        return Center(
          key: Key('estado_empty'),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.garage_outlined, size: 52),
                const SizedBox(height: 12),
                const Text(
                  'Nenhum veiculo ou revisao cadastrado ainda.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => _abrirFormulario(),
                  icon: const Icon(Icons.add),
                  label: const Text('Cadastrar primeiro veiculo'),
                ),
              ],
            ),
          ),
        );

      case TelaStatus.success:
        final itens = estado.data ?? const <VeiculoRevisao>[];
        return ListView.separated(
          key: const Key('estado_success_lista'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          itemCount: itens.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = itens[index];
            return Card(
              child: ListTile(
                leading: Icon(
                  item.semFoto ? Icons.directions_car : Icons.photo,
                ),
                title: Text('${item.modelo} • ${item.placa}'),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text('Servico: ${item.servico}'),
                    Text(
                        'Oficina: ${item.enderecoOficina} (${item.cepOficina})'),
                    Text(
                      item.semFoto ? 'Foto: Sem foto' : 'Foto: Anexada',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: Key('editar_${item.id}'),
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit),
                      onPressed: () => _abrirFormulario(item: item),
                    ),
                    IconButton(
                      key: Key('excluir_${item.id}'),
                      tooltip: 'Excluir',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmarExclusao(item),
                    ),
                  ],
                ),
              ),
            );
          },
        );
    }
  }
}
