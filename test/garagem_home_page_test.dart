import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garagem_hub/core/models/veiculo_revisao.dart';
import 'package:garagem_hub/features/garagem/data/garagem_repository.dart';
import 'package:garagem_hub/features/garagem/view/garagem_home_page.dart';
import 'package:garagem_hub/features/garagem/viewmodel/garagem_viewmodel.dart';

class _FakeUser implements User {
  @override
  final String uid;
  _FakeUser(this.uid);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirebaseAuth implements FirebaseAuth {
  @override
  Future<void> signOut() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRepository implements GaragemRepository {
  bool falharNaProxima = false;
  bool retornarVazio = false;
  bool usarCache = false;
  int chamadas = 0;

  @override
  Future<String> consultarEnderecoPorCep(String cep) async {
    return 'Praca da Se - Sao Paulo/SP';
  }

  @override
  Future<RepositorioResultado<List<VeiculoRevisao>>> listarPorUsuario(
    String uid, {
    bool simularFalhaRemota = false,
  }) async {
    chamadas++;
    if (falharNaProxima) {
      throw Exception('Falha de rede simulada');
    }
    if (retornarVazio) {
      return RepositorioResultado(
        data: const [],
        veioDoCache: false,
        atualizadoEm: DateTime(2026, 12, 2, 18, 0),
      );
    }
    return RepositorioResultado(
      data: [
        VeiculoRevisao(
          id: 'doc_1',
          ownerId: uid,
          modelo: 'Yamaha XJ6',
          placa: 'BRA2E19',
          servico: 'Alinhamento e revisao',
          cepOficina: '01001000',
          enderecoOficina: 'Praca da Se - Sao Paulo/SP',
          semFoto: true,
          atualizadoEm: DateTime(2026, 12, 2, 18, 0),
        ),
      ],
      veioDoCache: usarCache,
      atualizadoEm: DateTime(2026, 12, 2, 17, 45),
    );
  }

  @override
  Future<void> criar(VeiculoRevisao item) async {}

  @override
  Future<void> atualizar(VeiculoRevisao item) async {}

  @override
  Future<void> remover(String id) async {}

  @override
  Future<void> limparCache(String uid) async {}
}

void main() {
  testWidgets('exibe estado empty quando nao ha veiculos', (tester) async {
    final repo = _FakeRepository()..retornarVazio = true;
    final vm = GaragemViewModel(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: GaragemHomePage(
          user: _FakeUser('user_1'),
          viewModel: vm,
          auth: _FakeFirebaseAuth(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('estado_empty')), findsOneWidget);
  });

  testWidgets('exibe estado success e indicador de cache offline', (tester) async {
    final repo = _FakeRepository()..usarCache = true;
    final vm = GaragemViewModel(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: GaragemHomePage(
          user: _FakeUser('user_1'),
          viewModel: vm,
          auth: _FakeFirebaseAuth(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('estado_success_lista')), findsOneWidget);
    expect(find.textContaining('Yamaha XJ6'), findsOneWidget);
    expect(find.textContaining('Cache local (modo offline)'), findsOneWidget);
  });

  testWidgets('exibe estado error e executa retry ao tocar em Tentar novamente',
      (tester) async {
    final repo = _FakeRepository()..falharNaProxima = true;
    final vm = GaragemViewModel(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: GaragemHomePage(
          user: _FakeUser('user_1'),
          viewModel: vm,
          auth: _FakeFirebaseAuth(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('estado_error')), findsOneWidget);

    repo.falharNaProxima = false;
    await tester.tap(find.byKey(const Key('botao_retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('estado_success_lista')), findsOneWidget);
    expect(repo.chamadas, greaterThanOrEqualTo(2));
  });
}
