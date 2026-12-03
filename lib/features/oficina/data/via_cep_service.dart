import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ServicoFalhaException implements Exception {
  final String mensagemAmigavel;
  const ServicoFalhaException(this.mensagemAmigavel);

  @override
  String toString() => mensagemAmigavel;
}

class ViaCepService {
  final http.Client _client;
  final Duration timeout;

  ViaCepService({
    http.Client? client,
    this.timeout = const Duration(seconds: 6),
  }) : _client = client ?? http.Client();

  Future<String> buscarEnderecoPorCep(String cepBruto) async {
    final cepLimpo = cepBruto.replaceAll(RegExp(r'[^0-9]'), '');
    if (cepLimpo.length != 8) {
      throw const ServicoFalhaException(
        'CEP invalido. Informe 8 digitos numericos.',
      );
    }

    final uri = Uri.parse('https://viacep.com.br/ws/$cepLimpo/json/');

    try {
      final response = await _client.get(uri).timeout(timeout);

      if (response.statusCode != 200) {
        throw ServicoFalhaException(
          'Servico de endereco indisponivel (HTTP ${response.statusCode}).',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ServicoFalhaException(
          'Resposta inesperada do servico de endereco.',
        );
      }

      if (decoded['erro'] == true || decoded['erro'] == 'true') {
        throw const ServicoFalhaException(
          'CEP nao encontrado na base do ViaCEP.',
        );
      }

      final logradouro = (decoded['logradouro'] ?? '').toString().trim();
      final bairro = (decoded['bairro'] ?? '').toString().trim();
      final localidade = (decoded['localidade'] ?? '').toString().trim();
      final uf = (decoded['uf'] ?? '').toString().trim();

      if (localidade.isEmpty || uf.isEmpty) {
        throw const ServicoFalhaException(
          'Dados incompletos retornados pelo servico de endereco.',
        );
      }

      final partes = [
        if (logradouro.isNotEmpty) logradouro,
        if (bairro.isNotEmpty) bairro,
        '$localidade/$uf',
      ];
      return partes.join(' - ');
    } on TimeoutException {
      throw const ServicoFalhaException(
        'Tempo limite esgotado ao consultar o endereco.',
      );
    } on ServicoFalhaException {
      rethrow;
    } catch (_) {
      throw const ServicoFalhaException(
        'Falha de conexao ao consultar o servico de endereco.',
      );
    }
  }
}
