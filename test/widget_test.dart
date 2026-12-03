import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garagem_hub/core/models/veiculo_revisao.dart';
import 'package:garagem_hub/features/garagem/data/garagem_repository.dart';
import 'package:garagem_hub/features/garagem/viewmodel/garagem_viewmodel.dart';
import 'package:garagem_hub/main.dart';

class _FakeAuthStream implements FirebaseAuth {
  @override
  Stream<User?> authStateChanges() => Stream<User?>.value(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopRepository implements GaragemRepository {
  @override
  Future<String> consultarEnderecoPorCep(String cep) async => '';

  @override
  Future<RepositorioResultado<List<VeiculoRevisao>>> listarPorUsuario(
    String uid, {
    bool simularFalhaRemota = false,
  }) async =>
      const RepositorioResultado(data: [], veioDoCache: false);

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
  testWidgets('GaragemHubApp exibe tela de acesso quando deslogado',
      (tester) async {
    final vm = GaragemViewModel(repository: _NoopRepository());
    await tester.pumpWidget(
      GaragemHubApp(auth: _FakeAuthStream(), viewModel: vm),
    );
    await tester.pumpAndSettle();

    expect(find.text('GaragemHub - Acesso'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
