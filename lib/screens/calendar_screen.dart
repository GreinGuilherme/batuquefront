import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/calendario_model.dart';
import '../providers/auth_provider.dart';
import '../providers/calendario_provider.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _mesAtual = DateTime.now();
  CalendarioResponse? _eventoSelecionado;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _carregarEventos();
    });
  }

  void _carregarEventos() {
    if (!mounted) return;
    final token = context.read<AuthProvider>().token;
    if (token != null) {
      context.read<CalendarioProvider>().fetchEventos(
        token,
        ano: _mesAtual.year,
        mes: _mesAtual.month,
      );
    }
  }

  void _proximoMes() {
    setState(() {
      _mesAtual = DateTime(_mesAtual.year, _mesAtual.month + 1, 1);
      _eventoSelecionado = null;
    });
    _carregarEventos();
  }

  void _mesAnterior() {
    setState(() {
      _mesAtual = DateTime(_mesAtual.year, _mesAtual.month - 1, 1);
      _eventoSelecionado = null;
    });
    _carregarEventos();
  }

  void _mostrarDialogCadastrarEvento([CalendarioResponse? eventoEdicao]) {
    final nomeController = TextEditingController(text: eventoEdicao?.nomeEvento ?? '');
    final descricaoController = TextEditingController(text: eventoEdicao?.descricao ?? '');
    DateTime dataSelecionada = eventoEdicao?.dataEvento ?? _mesAtual;
    String tipoSelecionado = eventoEdicao?.tipoEventoCalendario ?? 'AVISO';
    bool recorrente = eventoEdicao?.eventoRecorrenteAnual ?? false;

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(eventoEdicao == null ? 'Novo Evento' : 'Editar Evento'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nomeController,
                        decoration: const InputDecoration(
                          labelText: 'Nome do Evento',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'O nome do evento é obrigatório';
                          }
                          if (v.length > 100) {
                            return 'Máximo de 100 caracteres';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: descricaoController,
                        decoration: const InputDecoration(
                          labelText: 'Descrição',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Data: ${DateFormat('dd/MM/yyyy').format(dataSelecionada)}',
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: context,
                                initialDate: dataSelecionada,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (d != null) {
                                setStateDialog(() => dataSelecionada = d);
                              }
                            },
                            child: const Text('Alterar'),
                          ),
                        ],
                      ),
                      DropdownButtonFormField<String>(
                        value: tipoSelecionado,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de Evento',
                        ),
                        validator: (v) => v == null || v.isEmpty ? 'O tipo de evento é obrigatório' : null,
                        items: ['AVISO', 'ANIVERSARIO', 'EVENTO']
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setStateDialog(() => tipoSelecionado = v);
                          }
                        },
                      ),
                      SwitchListTile(
                        title: const Text('Recorrente anualmente?'),
                        value: recorrente,
                        onChanged: (v) => setStateDialog(() => recorrente = v),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                if (eventoEdicao != null)
                  TextButton(
                    onPressed: () async {
                      if (eventoEdicao.id == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Não é possível excluir: ID do evento não encontrado.')),
                        );
                        return;
                      }

                      final confirmar = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Excluir Evento'),
                          content: const Text('Tem certeza que deseja excluir este evento?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancelar'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text(
                                'Excluir',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirmar == true && mounted) {
                        final token = context.read<AuthProvider>().token;
                        if (token == null) return;
                        
                        final provedor = context.read<CalendarioProvider>();
                        final sucesso = await provedor.deletarEvento(token, eventoEdicao.id!);
                        
                        if (mounted) {
                          if (sucesso) {
                            Navigator.pop(context); // Fechar o dialog de edição
                            setState(() {
                              _eventoSelecionado = null; // Limpar a seleção na tela principal
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Evento excluído com sucesso!')),
                            );
                            _carregarEventos();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(provedor.error ?? 'Erro ao excluir evento'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      }
                    },
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Excluir'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final token = context.read<AuthProvider>().token;
                      if (token == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Usuário não autenticado.'),
                          ),
                        );
                        return;
                      }

                      final request = CalendarioRequest(
                        nomeEvento: nomeController.text,
                        descricao: descricaoController.text,
                        dataEvento: dataSelecionada,
                        tipoEventoCalendario: tipoSelecionado,
                        eventoRecorrenteAnual: recorrente,
                        dataCriacao: DateTime.now(),
                      );

                      final provedor = context.read<CalendarioProvider>();
                      bool sucesso = false;
                      
                      if (eventoEdicao != null && eventoEdicao.id != null) {
                        sucesso = await provedor.atualizarEvento(
                          token,
                          eventoEdicao.id!,
                          request,
                        );
                      } else {
                        sucesso = await provedor.cadastrarEvento(
                          token,
                          request,
                        );
                      }

                      if (mounted) {
                        if (sucesso) {
                          Navigator.pop(context);
                          setState(() {
                            _eventoSelecionado = null; // Atualizar a tela
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(eventoEdicao != null ? 'Evento atualizado com sucesso!' : 'Evento cadastrado com sucesso!'),
                            ),
                          );
                          _carregarEventos();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                provedor.error ?? 'Erro ao salvar evento',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    }
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  List<DateTime?> _gerarDiasDoMes() {
    List<DateTime?> dias = [];
    DateTime primeiroDia = DateTime(_mesAtual.year, _mesAtual.month, 1);
    int primeiroDiaSemana = primeiroDia.weekday;

    // Ajuste para semana começar no Domingo (Dart: Seg=1, Dom=7)
    int espacosVazios = primeiroDiaSemana == 7 ? 0 : primeiroDiaSemana;
    for (int i = 0; i < espacosVazios; i++) {
      dias.add(null); // Dias em branco no início da grade
    }

    int totalDias = DateTime(_mesAtual.year, _mesAtual.month + 1, 0).day;
    for (int i = 1; i <= totalDias; i++) {
      dias.add(DateTime(_mesAtual.year, _mesAtual.month, i));
    }
    return dias;
  }

  static const List<String> _mesesPtBr = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  @override
  Widget build(BuildContext context) {
    List<DateTime?> dias = _gerarDiasDoMes();
    List<String> diasDaSemana = [
      'Dom',
      'Seg',
      'Ter',
      'Qua',
      'Qui',
      'Sex',
      'Sáb',
    ];

    final calendarioProvider = context.watch<CalendarioProvider>();
    final eventosDoMes = calendarioProvider.eventos;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Calendário"),
        actions: [
          Consumer<AuthProvider>(
            builder: (context, auth, _) {
              if (auth.userRole == 'ADM') {
                return IconButton(
                  icon: const Icon(
                    Icons.add,
                    size: 32,
                  ),
                  onPressed: _mostrarDialogCadastrarEvento,
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // CABEÇALHO DO CALENDÁRIO
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _mesAnterior,
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _mesAtual.month,
                    icon: const Icon(Icons.arrow_drop_down),
                    items: List.generate(
                      12,
                      (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text(
                          _mesesPtBr[index],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    onChanged: (novoMes) {
                      if (novoMes != null) {
                        setState(() {
                          _mesAtual = DateTime(_mesAtual.year, novoMes, 1);
                          _eventoSelecionado = null;
                        });
                        _carregarEventos();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _mesAtual.year,
                    icon: const Icon(Icons.arrow_drop_down),
                    items: List.generate(
                      101,
                      (index) => DropdownMenuItem(
                        value: 2000 + index,
                        child: Text(
                          "${2000 + index}",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    onChanged: (novoAno) {
                      if (novoAno != null) {
                        setState(() {
                          _mesAtual = DateTime(novoAno, _mesAtual.month, 1);
                          _eventoSelecionado = null;
                        });
                        _carregarEventos();
                      }
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _proximoMes,
                ),
              ],
            ),
          ),

          // DIAS DA SEMANA
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: diasDaSemana
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          // GRADE DO CALENDÁRIO (As caixas de cada dia)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: RefreshIndicator(
                onRefresh: () async {
                  _carregarEventos();
                },
                child: GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 0.6, // Deixa a caixa mais alta
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                  ),
                  itemCount: dias.length,
                  itemBuilder: (context, index) {
                    DateTime? dia = dias[index];
                    if (dia == null) {
                      return Container(
                        color: Theme.of(context).disabledColor.withOpacity(0.1),
                      );
                    }

                    // Puxa os eventos do provedor ao invés da lista mock
                    List<CalendarioResponse> eventosDoDia = eventosDoMes
                        .where(
                          (e) =>
                              e.dataEvento.year == dia.year &&
                              e.dataEvento.month == dia.month &&
                              e.dataEvento.day == dia.day,
                        )
                        .toList();

                    return Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                        ),
                        color: Theme.of(context).cardColor,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(2.0),
                            child: Text(
                              "${dia.day}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            child: eventosDoDia.isEmpty
                                ? const SizedBox() // Se não tiver evento, deixa a caixa vazia
                                : ListView.builder(
                                    padding: EdgeInsets.zero, // Remove o padding padrão da ListView
                                    itemCount: eventosDoDia.length,
                                    itemBuilder: (context, i) {
                                      final evento = eventosDoDia[i];
                                      return InkWell(
                                        onTap: () => setState(
                                          () => _eventoSelecionado = evento,
                                        ),
                                        child: Container(
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 2,
                                            vertical: 1,
                                          ),
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .primaryColor
                                                .withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            evento.nomeEvento,
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // CAIXA DE ANOTAÇÕES DO EVENTO (Abaixo do calendário)
          if (_eventoSelecionado != null)
            Expanded(
              flex: 1,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).primaryColor.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _eventoSelecionado!.nomeEvento,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Consumer<AuthProvider>(
                          builder: (context, auth, _) {
                            if (auth.userRole == 'ADM') {
                              return IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _mostrarDialogCadastrarEvento(_eventoSelecionado),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            setState(() {
                              _eventoSelecionado = null;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Tipo: ${_eventoSelecionado!.tipoEventoCalendario}",
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          _eventoSelecionado!.descricao ?? "Sem anotações.",
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
