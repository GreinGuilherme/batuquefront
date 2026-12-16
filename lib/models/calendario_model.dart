class CalendarioRequest {
  String nomeEvento;
  String descricao;
  DateTime dataEvento;
  String tipoEventoCalendario;
  bool eventoRecorrenteAnual;
  DateTime dataCriacao;

  CalendarioRequest({
    required this.nomeEvento,
    required this.descricao,
    required this.dataEvento,
    required this.tipoEventoCalendario,
    required this.eventoRecorrenteAnual,
    required this.dataCriacao,
  });

  Map<String, dynamic> toJson() {
    return {
      'nomeEvento': nomeEvento,
      'descricao': descricao,
      'dataEvento': "${dataEvento.year.toString().padLeft(4, '0')}-${dataEvento.month.toString().padLeft(2, '0')}-${dataEvento.day.toString().padLeft(2, '0')}", 
      'tipoEventoCalendario': tipoEventoCalendario,
      'eventoRecorrenteAnual': eventoRecorrenteAnual,
      'dataCriacao': dataCriacao.toIso8601String(),
    };
  }
}

class CalendarioResponse {
  int? id;
  String nomeEvento;
  String? descricao;
  DateTime dataEvento;
  String tipoEventoCalendario;
  bool? eventoRecorrenteAnual;

  CalendarioResponse({
    this.id,
    required this.nomeEvento,
    this.descricao,
    required this.dataEvento,
    required this.tipoEventoCalendario,
    this.eventoRecorrenteAnual,
  });

  factory CalendarioResponse.fromJson(Map<String, dynamic> json) {
    return CalendarioResponse(
      id: json['id'],
      nomeEvento: json['nomeEvento'],
      descricao: json['descricao'],
      dataEvento: DateTime.parse(json['dataEvento']),
      tipoEventoCalendario: json['tipoEventoCalendario'],
      eventoRecorrenteAnual: json['eventoRecorrenteAnual'],
    );
  }
}
