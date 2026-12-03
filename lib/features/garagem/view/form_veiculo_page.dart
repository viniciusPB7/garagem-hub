import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/models/veiculo_revisao.dart';
import '../data/foto_veiculo_service.dart';
import '../viewmodel/garagem_viewmodel.dart';

class FormVeiculoPage extends StatefulWidget {
  final String uid;
  final GaragemViewModel viewModel;
  final VeiculoRevisao? itemExistente;

  const FormVeiculoPage({
    super.key,
    required this.uid,
    required this.viewModel,
    this.itemExistente,
  });

  @override
  State<FormVeiculoPage> createState() => _FormVeiculoPageState();
}

class _FormVeiculoPageState extends State<FormVeiculoPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _modeloController;
  late final TextEditingController _placaController;
  late final TextEditingController _servicoController;
  late final TextEditingController _cepController;
  late final TextEditingController _enderecoController;

  String? _fotoPath;
  bool _semFoto = false;
  String? _avisoMidia;
  bool _mostraDicaConfiguracoes = false;

  bool get _editando => widget.itemExistente != null;

  @override
  void initState() {
    super.initState();
    final item = widget.itemExistente;
    _modeloController = TextEditingController(text: item?.modelo ?? '');
    _placaController = TextEditingController(text: item?.placa ?? '');
    _servicoController = TextEditingController(text: item?.servico ?? '');
    _cepController = TextEditingController(text: item?.cepOficina ?? '');
    _enderecoController =
        TextEditingController(text: item?.enderecoOficina ?? '');
    _fotoPath = item?.fotoPath;
    _semFoto = item?.semFoto ?? false;

    widget.viewModel.addListener(_onViewModelChanged);
  }

  void _onViewModelChanged() {
    if (!mounted) return;
    final endereco = widget.viewModel.enderecoConsultado;
    if (endereco != null && endereco.isNotEmpty) {
      _enderecoController.text = endereco;
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    _modeloController.dispose();
    _placaController.dispose();
    _servicoController.dispose();
    _cepController.dispose();
    _enderecoController.dispose();
    super.dispose();
  }

  Future<void> _consultarCep() async {
    await widget.viewModel.buscarEnderecoPorCep(_cepController.text);
  }

  Future<void> _escolherFoto() async {
    final resultado = await widget.viewModel.selecionarFoto();
    if (!mounted) return;

    setState(() {
      _avisoMidia = resultado.mensagem;
      _mostraDicaConfiguracoes =
          resultado.status == ResultadoSelecaoFotoStatus.permissaoNegada;

      if (resultado.possuiFoto) {
        _fotoPath = resultado.caminhoArquivo;
        _semFoto = false;
      }
    });
  }

  void _escolherSemFoto() {
    setState(() {
      _fotoPath = null;
      _semFoto = true;
      _mostraDicaConfiguracoes = false;
      _avisoMidia = 'Registro configurado para salvar sem foto.';
    });
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final agora = DateTime.now();
    final registro = VeiculoRevisao(
      id: widget.itemExistente?.id ?? '',
      ownerId: widget.uid,
      modelo: _modeloController.text.trim(),
      placa: _placaController.text.trim().toUpperCase(),
      servico: _servicoController.text.trim(),
      cepOficina: _cepController.text.trim(),
      enderecoOficina: _enderecoController.text.trim(),
      fotoPath: _semFoto ? null : _fotoPath,
      semFoto: _semFoto || (_fotoPath == null || _fotoPath!.isEmpty),
      atualizadoEm: agora,
    );

    final ok = _editando
        ? await widget.viewModel.atualizarItem(registro)
        : await widget.viewModel.salvarNovo(registro);

    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nao foi possivel salvar o registro no Firestore.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final temArquivoLocal =
        !_semFoto && _fotoPath != null && File(_fotoPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title:
            Text(_editando ? 'Editar veiculo/revisao' : 'Novo veiculo/revisao'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('campo_modelo'),
                controller: _modeloController,
                decoration: const InputDecoration(
                  labelText: 'Veiculo / Modelo (ex.: Honda Civic 2021)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o modelo' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('campo_placa'),
                controller: _placaController,
                decoration: const InputDecoration(
                  labelText: 'Placa',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe a placa' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('campo_servico'),
                controller: _servicoController,
                decoration: const InputDecoration(
                  labelText: 'Revisao / Servico (ex.: Troca de oleo e filtros)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o servico'
                    : null,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('campo_cep'),
                      controller: _cepController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'CEP da oficina (ViaCEP)',
                        hintText: '01001000',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Informe o CEP'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      key: const Key('botao_buscar_cep'),
                      onPressed: vm.consultandoCep ? null : _consultarCep,
                      child: vm.consultandoCep
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Buscar CEP'),
                    ),
                  ),
                ],
              ),
              if (vm.erroCep != null) ...[
                const SizedBox(height: 6),
                Text(
                  vm.erroCep!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('campo_endereco'),
                controller: _enderecoController,
                decoration: const InputDecoration(
                  labelText: 'Endereco da oficina',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe ou consulte o endereco'
                    : null,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Anexo de foto (opcional)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      if (temArquivoLocal) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(_fotoPath!),
                            height: 150,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ] else ...[
                        const Text(
                          'Nenhuma foto anexada. O registro pode ser salvo sem foto.',
                        ),
                        const SizedBox(height: 8),
                      ],
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: const Key('botao_escolher_foto'),
                            onPressed: _escolherFoto,
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Selecionar foto'),
                          ),
                          TextButton(
                            key: const Key('botao_salvar_sem_foto'),
                            onPressed: _escolherSemFoto,
                            child: const Text('Salvar sem foto'),
                          ),
                        ],
                      ),
                      if (_avisoMidia != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _avisoMidia!,
                          style: TextStyle(
                            color: _mostraDicaConfiguracoes
                                ? Theme.of(context).colorScheme.error
                                : Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ],
                      if (_mostraDicaConfiguracoes) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Para liberar a galeria manualmente: abra Ajustes do Android -> Aplicativos -> GaragemHub -> Permissoes.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('botao_salvar_veiculo'),
                onPressed: vm.salvando ? null : _salvar,
                child: vm.salvando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _editando ? 'Salvar alteracoes' : 'Cadastrar registro'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
