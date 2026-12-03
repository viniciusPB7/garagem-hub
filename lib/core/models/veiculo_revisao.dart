class VeiculoRevisao {
  final String id;
  final String ownerId;
  final String modelo;
  final String placa;
  final String servico;
  final String cepOficina;
  final String enderecoOficina;
  final String? fotoPath;
  final bool semFoto;
  final DateTime atualizadoEm;

  const VeiculoRevisao({
    required this.id,
    required this.ownerId,
    required this.modelo,
    required this.placa,
    required this.servico,
    required this.cepOficina,
    required this.enderecoOficina,
    this.fotoPath,
    this.semFoto = false,
    required this.atualizadoEm,
  });

  VeiculoRevisao copyWith({
    String? id,
    String? ownerId,
    String? modelo,
    String? placa,
    String? servico,
    String? cepOficina,
    String? enderecoOficina,
    String? fotoPath,
    bool? semFoto,
    DateTime? atualizadoEm,
  }) {
    return VeiculoRevisao(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      modelo: modelo ?? this.modelo,
      placa: placa ?? this.placa,
      servico: servico ?? this.servico,
      cepOficina: cepOficina ?? this.cepOficina,
      enderecoOficina: enderecoOficina ?? this.enderecoOficina,
      fotoPath: fotoPath ?? this.fotoPath,
      semFoto: semFoto ?? this.semFoto,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'modelo': modelo,
      'placa': placa,
      'servico': servico,
      'cepOficina': cepOficina,
      'enderecoOficina': enderecoOficina,
      'fotoPath': semFoto ? null : fotoPath,
      'semFoto': semFoto,
      'atualizadoEm': atualizadoEm.toIso8601String(),
    };
  }

  factory VeiculoRevisao.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['atualizadoEm'];
    DateTime parsedDate = DateTime.now();
    if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }
    return VeiculoRevisao(
      id: id,
      ownerId: (map['ownerId'] ?? '') as String,
      modelo: (map['modelo'] ?? '') as String,
      placa: (map['placa'] ?? '') as String,
      servico: (map['servico'] ?? '') as String,
      cepOficina: (map['cepOficina'] ?? '') as String,
      enderecoOficina: (map['enderecoOficina'] ?? '') as String,
      fotoPath: map['fotoPath'] as String?,
      semFoto: (map['semFoto'] ?? false) as bool,
      atualizadoEm: parsedDate,
    );
  }
}
