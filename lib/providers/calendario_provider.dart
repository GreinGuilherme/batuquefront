import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/calendario_model.dart';
import '../models/sync_event.dart';
import '../services/api_config.dart';

class CalendarioProvider with ChangeNotifier {
  List<CalendarioResponse> _eventos = [];
  bool _isLoading = false;
  String? _error;

  List<CalendarioResponse> get eventos => _eventos;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // A baseUrl centralizada da ApiConfig
  String get baseUrl => '${ApiConfig.baseUrl}/calendario';

  Future<void> fetchEventos(
    String? token, {
    required int ano,
    required int mes,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final mesFormatado = mes.toString().padLeft(2, '0');
      final anoFormatado = ano.toString();
      final String url = '$baseUrl/buscar/$mesFormatado/$anoFormatado';

      final headers = {
        'Content-Type': 'application/json',
        'x-app-batuque': 'GiraSegura2026',
      };

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final String responseBody = utf8.decode(response.bodyBytes);
        final List<dynamic> data = jsonDecode(responseBody);
        _eventos = data
            .map((json) => CalendarioResponse.fromJson(json))
            .toList();
      } else {
        _error =
            'Erro ao buscar eventos: ${response.statusCode} - ${response.body}';
      }
    } catch (e) {
      _error = 'Erro de conexão: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> cadastrarEvento(String token, CalendarioRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cadastrar'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'x-app-batuque': 'GiraSegura2026',
        },
        body: jsonEncode(request.toJson()),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        _error =
            'Erro ao cadastrar evento: ${response.statusCode} - ${response.body}';
        return false;
      }
    } catch (e) {
      _error = 'Erro de conexão: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> atualizarEvento(String token, int id, CalendarioRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/atualizar/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'x-app-batuque': 'GiraSegura2026',
        },
        body: jsonEncode(request.toJson()),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      } else {
        _error = 'Erro ao atualizar evento: ${response.statusCode} - ${response.body}';
        return false;
      }
    } catch (e) {
      _error = 'Erro de conexão: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deletarEvento(String token, int id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/calendario/deletar/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'x-app-batuque': 'GiraSegura2026',
        },
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        _eventos.removeWhere((e) => e.id == id);
        return true;
      } else {
        _error = 'Erro ao deletar evento: ${response.statusCode} - ${response.body}';
        return false;
      }
    } catch (e) {
      _error = 'Erro de conexão: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void sincronizar(SyncEvent event) {
    if (kDebugMode) {
      debugPrint('🔄 [CalendarioProvider.sincronizar] Ação: "${event.acao}", Dados: ${event.dados}');
    }

    if (event.acao == 'CREATE') {
      if (event.dados is Map<String, dynamic>) {
        final calendario = CalendarioResponse.fromJson(event.dados as Map<String, dynamic>);
        final index = _eventos.indexWhere((e) => e.id == calendario.id);
        if (index == -1) {
          _eventos.add(calendario);
        } else {
          _eventos[index] = calendario;
        }
        notifyListeners();
      }
    } else if (event.acao == 'UPDATE') {
      if (event.dados is Map<String, dynamic>) {
        final calendario = CalendarioResponse.fromJson(event.dados as Map<String, dynamic>);
        final index = _eventos.indexWhere((e) => e.id == calendario.id);
        if (index != -1) {
          _eventos[index] = calendario;
        } else {
          _eventos.add(calendario);
        }
        notifyListeners();
      }
    } else if (event.acao == 'DELETE') {
      final id = event.idParaDeletar;
      if (id != null) {
        _eventos.removeWhere((e) => e.id == id);
        notifyListeners();
      }
    }
  }
}
