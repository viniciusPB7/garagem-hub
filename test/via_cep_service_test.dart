import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:garagem_hub/core/models/veiculo_revisao.dart';
import 'package:garagem_hub/features/garagem/data/garagem_cache_service.dart';
import 'package:garagem_hub/features/oficina/data/via_cep_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ViaCepService', () {
    test('retorna endereco formatado quando CEP existe', () async {
      final client = MockClient((request) async {
        expect(
            request.url.toString(), 'https://viacep.com.br/ws/01001000/json/');
        return http.Response(
          '{"logradouro":"Praca da Se","bairro":"Se","localidade":"Sao Paulo","uf":"SP"}',
          200,
        );
      });

      final service = ViaCepService(client: client);
      final endereco = await service.buscarEnderecoPorCep('01001-000');

      expect(endereco, 'Praca da Se - Se - Sao Paulo/SP');
    });

    test('lanca ServicoFalhaException quando CEP tem menos de 8 digitos',
        () async {
      final service = ViaCepService(
          client: MockClient((_) async => http.Response('{}', 200)));

      expect(
        () => service.buscarEnderecoPorCep('123'),
        throwsA(isA<ServicoFalhaException>()),
      );
    });

    test('lanca ServicoFalhaException quando ViaCEP retorna erro=true',
        () async {
      final client =
          MockClient((_) async => http.Response('{"erro":true}', 200));
      final service = ViaCepService(client: client);

      expect(
        () => service.buscarEnderecoPorCep('99999999'),
        throwsA(isA<ServicoFalhaException>()),
      );
    });

    test('lanca ServicoFalhaException em timeout ou falha HTTP', () async {
      final clientTimeout = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        return http.Response('{}', 200);
      });
      final serviceTimeout = ViaCepService(
        client: clientTimeout,
        timeout: const Duration(milliseconds: 20),
      );

      expect(
        () => serviceTimeout.buscarEnderecoPorCep('01001000'),
        throwsA(isA<ServicoFalhaException>()),
      );

      final client500 = MockClient((_) async => http.Response('Erro', 503));
      final service500 = ViaCepService(client: client500);

      expect(
        () => service500.buscarEnderecoPorCep('01001000'),
        throwsA(isA<ServicoFalhaException>()),
      );
    });
  });

  group('GaragemCacheService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('isola cache por uid e remove apenas dados do uid ao limpar sessao',
        () async {
      final cache = GaragemCacheService();
      final agora = DateTime(2026, 12, 2, 18, 0);

      final itemUserA = VeiculoRevisao(
        id: '1',
        ownerId: 'uid_a',
        modelo: 'Civic',
        placa: 'ABC1D23',
        servico: 'Revisao 20k',
        cepOficina: '01001000',
        enderecoOficina: 'Praca da Se - Sao Paulo/SP',
        semFoto: true,
        atualizadoEm: agora,
      );

      final itemUserB = VeiculoRevisao(
        id: '2',
        ownerId: 'uid_b',
        modelo: 'Corolla',
        placa: 'XYZ9A87',
        servico: 'Troca de oleo',
        cepOficina: '30140071',
        enderecoOficina: 'Lourdes - Belo Horizonte/MG',
        semFoto: true,
        atualizadoEm: agora,
      );

      await cache.salvarCache('uid_a', [itemUserA]);
      await cache.salvarCache('uid_b', [itemUserB]);

      final snapA = await cache.lerCache('uid_a');
      final snapB = await cache.lerCache('uid_b');

      expect(snapA.itens.length, 1);
      expect(snapA.itens.first.modelo, 'Civic');
      expect(snapA.salvoEm, isNotNull);

      expect(snapB.itens.length, 1);
      expect(snapB.itens.first.modelo, 'Corolla');

      await cache.limparCacheUsuario('uid_a');
      final snapAAposLogout = await cache.lerCache('uid_a');
      final snapBAposLogout = await cache.lerCache('uid_b');

      expect(snapAAposLogout.temDados, isFalse);
      expect(snapBAposLogout.temDados, isTrue);
    });
  });
}
