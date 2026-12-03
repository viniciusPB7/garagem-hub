import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

enum ResultadoSelecaoFotoStatus {
  selecionada,
  cancelada,
  permissaoNegada,
  indisponivel,
}

class ResultadoSelecaoFoto {
  final ResultadoSelecaoFotoStatus status;
  final String? caminhoArquivo;
  final String mensagem;

  const ResultadoSelecaoFoto({
    required this.status,
    this.caminhoArquivo,
    required this.mensagem,
  });

  bool get possuiFoto =>
      status == ResultadoSelecaoFotoStatus.selecionada &&
      caminhoArquivo != null &&
      caminhoArquivo!.isNotEmpty;
}

class FotoVeiculoService {
  final ImagePicker _picker;

  FotoVeiculoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  Future<ResultadoSelecaoFoto> escolherFotoGaleria() async {
    try {
      final XFile? arquivo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1280,
      );

      if (arquivo == null) {
        debugPrint('[FotoVeiculoService] Selecao cancelada pelo usuario.');
        return const ResultadoSelecaoFoto(
          status: ResultadoSelecaoFotoStatus.cancelada,
          mensagem: 'Selecao cancelada. Voce pode salvar sem foto.',
        );
      }

      debugPrint('[FotoVeiculoService] Imagem selecionada com sucesso.');
      return ResultadoSelecaoFoto(
        status: ResultadoSelecaoFotoStatus.selecionada,
        caminhoArquivo: arquivo.path,
        mensagem: 'Foto anexada ao registro.',
      );
    } on PlatformException catch (e) {
      final codigo = e.code.toLowerCase();
      if (codigo.contains('denied') || codigo.contains('permission')) {
        debugPrint('[FotoVeiculoService] Permissao de galeria negada.');
        return const ResultadoSelecaoFoto(
          status: ResultadoSelecaoFotoStatus.permissaoNegada,
          mensagem:
              'Permissao de acesso a galeria negada. Voce pode salvar sem foto ou abrir as configuracoes.',
        );
      }
      debugPrint('[FotoVeiculoService] Recurso de imagem indisponivel.');
      return const ResultadoSelecaoFoto(
        status: ResultadoSelecaoFotoStatus.indisponivel,
        mensagem:
            'Seletor de imagem indisponivel neste dispositivo. Voce pode salvar sem foto.',
      );
    } catch (_) {
      debugPrint('[FotoVeiculoService] Falha ao acessar seletor de imagem.');
      return const ResultadoSelecaoFoto(
        status: ResultadoSelecaoFotoStatus.indisponivel,
        mensagem:
            'Nao foi possivel abrir a galeria agora. Voce pode salvar sem foto.',
      );
    }
  }

  Future<void> descartarFotoLocal(String? caminhoArquivo) async {
    if (caminhoArquivo == null || caminhoArquivo.isEmpty) return;
    try {
      final file = File(caminhoArquivo);
      if (await file.exists()) {
        await file.delete();
        debugPrint('[FotoVeiculoService] Anexo local removido.');
      }
    } catch (_) {
      debugPrint('[FotoVeiculoService] Falha ao limpar anexo local.');
    }
  }
}
