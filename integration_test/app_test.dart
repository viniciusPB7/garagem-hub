import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garagem_hub/core/models/veiculo_revisao.dart';
import 'package:garagem_hub/features/garagem/data/garagem_repository.dart';
import 'package:garagem_hub/features/garagem/view/form_veiculo_page.dart';
import 'package:garagem_hub/features/garagem/viewmodel/garagem_viewmodel.dart';
import 'package:integration_test/integration_test.dart';

class _InMemoryGaragemRepository extends GaragemRepository {
  final List<VeiculoRevisao> _itens = [];

  _InMemoryGaragemRepository() : super();

  @override
  Future<String> consultarEnderecoPorCep(String cep) async {
    return 'Rua das Oficinas, 120 - Centro - Sao Paulo/SP';
  }

  @override
  Future<RepositorioResultado<List<VeiculoRevisao>>> listarPorUsuario(
    String uid, {
    bool simularFalhaRemota = false,
  }) async {
    return RepositorioResultado(
      data: List<VeiculoRevisao>.from(_itens),
      veioDoCache: false,
      atualizadoEm: DateTime.now(),
    );
  }

  @override
  Future<void> criar(VeiculoRevisao item) async {
    _itens.add(item.copyWith(id: 'item_${_itens.length + 1}'));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('fluxo integrado de consulta de CEP, opcao sem foto e salvamento',
      (tester) async {
    final repo = _InMemoryGaragemRepository();
    final vm = GaragemViewModel(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: FormVeiculoPage(uid: 'uid_teste', viewModel: vm),
      ),
    );

    await tester.enterText(
        find.byKey(const Key('campo_modelo')), 'Honda Civic');
    await tester.enterText(find.byKey(const Key('campo_placa')), 'QWE1R23');
    await tester.enterText(
      find.byKey(const Key('campo_servico')),
      'Troca de oleo e filtro',
    );
    await tester.enterText(find.byKey(const Key('campo_cep')), '01001000');

    await tester.tap(find.byKey(const Key('botao_buscar_cep')));
    await tester.pumpAndSettle();

    expect(
      find.text('Rua das Oficinas, 120 - Centro - Sao Paulo/SP'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('botao_salvar_sem_foto')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('botao_salvar_veiculo')));
    await tester.pumpAndSettle();

    expect(vm.estadoLista.data?.length, 1);
    expect(vm.estadoLista.data?.first.modelo, 'Honda Civic');
    expect(vm.estadoLista.data?.first.semFoto, isTrue);
  });
}
