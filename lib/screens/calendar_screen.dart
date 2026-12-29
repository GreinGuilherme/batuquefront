import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/calendario_model.dart';
import '../providers/auth_provider.dart';
import '../providers/calendario_provider.dart';
import '../theme/app_theme.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _mesAtual = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Esconder a barra de navegação do Android
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _carregarEventos();
    });
  }

  @override
  void dispose() {
    // Restaurar as barras do Android ao sair
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _carregarEventos() {
    if (!mounted) return;
    final token = context.read<AuthProvider>().token;
    context.read<CalendarioProvider>().fetchEventos(
      token,
      ano: _mesAtual.year,
      mes: _mesAtual.month,
    );
  }

  void _proximoMes() {
    setState(() {
      _mesAtual = DateTime(_mesAtual.year, _mesAtual.month + 1, 1);
    });
    _carregarEventos();
  }

  void _mesAnterior() {
    setState(() {
      _mesAtual = DateTime(_mesAtual.year, _mesAtual.month - 1, 1);
    });
    _carregarEventos();
  }

  void _mostrarDialogCadastrarEvento([CalendarioResponse? eventoEdicao]) {
    final nomeController = TextEditingController(text: eventoEdicao?.nomeEvento ?? '');
    final descricaoController = TextEditingController(text: eventoEdicao?.descricao ?? '');
    DateTime agora = DateTime.now();
    DateTime dataSelecionada = eventoEdicao?.dataEvento ?? 
        DateTime(_mesAtual.year, _mesAtual.month, _mesAtual.month == agora.month ? agora.day : 1, agora.hour, agora.minute);
    String tipoSelecionado = eventoEdicao?.tipoEventoCalendario ?? 'AVISO';
    bool recorrente = eventoEdicao?.eventoRecorrenteAnual ?? false;

    final formKey = GlobalKey<FormState>();

    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setStateDialog) {
              return Scaffold(
                appBar: AppBar(
                  title: Text(eventoEdicao == null ? 'Novo Evento' : 'Editar Evento'),
                  leading: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  actions: [
                    if (eventoEdicao != null)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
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
                                Navigator.pop(context); // Fechar a tela de edição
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
                      ),
                  ],
                ),
                body: SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: descricaoController,
                            maxLines: null, // Permite infinitas linhas, quebrando com enter
                            minLines: 3,
                            keyboardType: TextInputType.multiline,
                            decoration: const InputDecoration(
                              labelText: 'Descrição',
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Data e Hora: ${DateFormat('dd/MM/yyyy HH:mm').format(dataSelecionada)}',
                                  style: const TextStyle(fontSize: 16),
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
                                    if (context.mounted) {
                                      final t = await showTimePicker(
                                        context: context,
                                        initialTime: TimeOfDay.fromDateTime(dataSelecionada),
                                      );
                                      if (t != null) {
                                        setStateDialog(() => dataSelecionada = DateTime(
                                          d.year,
                                          d.month,
                                          d.day,
                                          t.hour,
                                          t.minute,
                                        ));
                                      }
                                    }
                                  }
                                },
                                child: const Text('Alterar'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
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
                          const SizedBox(height: 16),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Recorrente anualmente?'),
                            value: recorrente,
                            activeColor: AppTheme.brightGold,
                            onChanged: (v) => setStateDialog(() => recorrente = v),
                          ),
                          const SizedBox(height: 32),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.brightGold,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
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
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _mostrarDetalhesEvento(CalendarioResponse evento) {
    String tipo = evento.tipoEventoCalendario;
    String tipoFormatado = tipo.isNotEmpty 
        ? '${tipo[0].toUpperCase()}${tipo.substring(1).toLowerCase()}'
        : tipo;

    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Detalhes do Evento'),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                Consumer<AuthProvider>(
                  builder: (context, auth, _) {
                    if (auth.userRole == 'ADM') {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              Navigator.pop(context); // Fechar tela de visualização
                              _mostrarDialogCadastrarEvento(evento); // Abrir edição
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              if (evento.id == null) {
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
                                final sucesso = await provedor.deletarEvento(token, evento.id!);
                                
                                if (mounted) {
                                  if (sucesso) {
                                    Navigator.pop(context); // Fechar a tela de detalhes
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
                          ),
                        ],
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.brightGold.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        tipoFormatado,
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? AppTheme.brightGold 
                              : AppTheme.spiritualGold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      evento.nomeEvento,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 32),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.grey),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('dd \'de\' MMMM \'de\' yyyy \'às\' HH:mm', 'pt_BR').format(evento.dataEvento),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    if (evento.eventoRecorrenteAnual == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: Row(
                          children: const [
                            Icon(Icons.repeat, color: Colors.grey),
                            SizedBox(width: 12),
                            Text(
                              'Recorrente Anualmente',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 32),
                    const Text(
                      "Descrição",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      (evento.descricao != null && evento.descricao!.trim().isNotEmpty) 
                          ? evento.descricao! 
                          : "Não há descrição para este evento.",
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: (evento.descricao != null && evento.descricao!.trim().isNotEmpty) 
                            ? null 
                            : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<DateTime> _gerarDiasDoMes() {
    List<DateTime> dias = [];
    DateTime primeiroDia = DateTime(_mesAtual.year, _mesAtual.month, 1);
    int primeiroDiaSemana = primeiroDia.weekday;

    // Ajuste para semana começar no Domingo (Dart: Seg=1, Dom=7)
    int espacosVazios = primeiroDiaSemana == 7 ? 0 : primeiroDiaSemana;
    
    // Dias do mês anterior
    for (int i = espacosVazios; i > 0; i--) {
      dias.add(DateTime(_mesAtual.year, _mesAtual.month, 1 - i));
    }

    // Dias do mês atual
    int totalDias = DateTime.utc(_mesAtual.year, _mesAtual.month + 1, 0).day;
    for (int i = 1; i <= totalDias; i++) {
      dias.add(DateTime(_mesAtual.year, _mesAtual.month, i));
    }
    
    // Dias do próximo mês para fechar a última semana
    int diasRestantes = (7 - (dias.length % 7)) % 7;
    for (int i = 1; i <= diasRestantes; i++) {
      dias.add(DateTime(_mesAtual.year, _mesAtual.month + 1, i));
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
    List<DateTime> dias = _gerarDiasDoMes();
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

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cellColor = isDarkMode ? Theme.of(context).cardColor : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;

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
                  onPressed: () => _mostrarDialogCadastrarEvento(),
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
                  icon: const Icon(Icons.chevron_left, size: 32),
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
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    onChanged: (novoMes) {
                      if (novoMes != null) {
                        setState(() {
                          _mesAtual = DateTime(_mesAtual.year, novoMes, 1);
                        });
                        _carregarEventos();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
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
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    onChanged: (novoAno) {
                      if (novoAno != null) {
                        setState(() {
                          _mesAtual = DateTime(novoAno, _mesAtual.month, 1);
                        });
                        _carregarEventos();
                      }
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, size: 32),
                  onPressed: _proximoMes,
                ),
              ],
            ),
          ),

          // DIAS DA SEMANA
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: diasDaSemana
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          // GRADE DO CALENDÁRIO (Estilo Google Calendar)
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _carregarEventos();
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  int rowCount = dias.length ~/ 7;
                  
                  // As margens do container são: left 8, right 8, top 4, bottom 8.
                  // Total horizontal = 16, Total vertical = 12.
                  // Borda do container = 1 de cada lado (total 2).
                  double availableWidth = constraints.maxWidth - 18;
                  double availableHeight = constraints.maxHeight - 14;
                  
                  // Espaçamento da grade
                  double totalCrossSpacing = 6 * 1.0;
                  double totalMainSpacing = (rowCount - 1) * 1.0;
                  
                  double cellWidth = (availableWidth - totalCrossSpacing) / 7;
                  double cellHeight = (availableHeight - totalMainSpacing) / rowCount;
                  
                  // Garante uma altura mínima para não quebrar o layout em telas muito pequenas
                  if (cellHeight < 60) {
                    cellHeight = 60;
                  }
                  
                  double aspectRatio = cellWidth / cellHeight;

                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Container(
                      margin: const EdgeInsets.only(left: 8.0, right: 8.0, bottom: 8.0, top: 4.0),
                      decoration: BoxDecoration(
                        color: Theme.of(context).dividerColor.withOpacity(0.4), // Cor das linhas da grade
                        borderRadius: BorderRadius.circular(12), // Bordas externas arredondadas
                        border: Border.all(
                          color: Theme.of(context).dividerColor.withOpacity(0.4),
                          width: 1, // Espessura da borda externa
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11), // Mantém a grade interna contida na borda arredondada
                        child: GridView.builder(
                          padding: EdgeInsets.zero, // Remove o padding padrão para igualar a borda inferior
                          shrinkWrap: true, // Permite que a altura acabe na exata última linha
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            childAspectRatio: aspectRatio, // Proporção calculada para preencher a tela
                            crossAxisSpacing: 1, // Espaço de 1px entre caixas cria a borda interna da grade
                            mainAxisSpacing: 1,
                          ),
                      itemCount: dias.length,
                      itemBuilder: (context, index) {
                        DateTime dia = dias[index];
                        bool isMesAtual = dia.month == _mesAtual.month;
                        
                        // Puxa os eventos do provedor
                        List<CalendarioResponse> eventosDoDia = eventosDoMes
                            .where(
                              (e) {
                                bool mesmoDiaEMes = e.dataEvento.month == dia.month && e.dataEvento.day == dia.day;
                                if (e.eventoRecorrenteAnual == true) {
                                  return mesmoDiaEMes;
                                }
                                return e.dataEvento.year == dia.year && mesmoDiaEMes;
                              }
                            )
                            .toList();

                        final isHoje = dia.year == DateTime.now().year &&
                            dia.month == DateTime.now().month &&
                            dia.day == DateTime.now().day;

                        // Cor do texto
                        Color? diaTextColor;
                        if (isHoje) {
                          diaTextColor = Theme.of(context).colorScheme.onPrimary;
                        } else if (isMesAtual) {
                          diaTextColor = textColor;
                        } else {
                          diaTextColor = textColor.withOpacity(0.35); // Dias de outros meses mais "apagados"
                        }

                        return Container(
                          color: isMesAtual ? cellColor : cellColor.withOpacity(0.85), // Fundo levemente mais escuro pra dias de outro mês
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(height: 4),
                              // Número do Dia (Circular se for hoje)
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: isHoje 
                                      ? Theme.of(context).colorScheme.primary 
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    "${dia.day}",
                                    style: TextStyle(
                                      fontWeight: isHoje ? FontWeight.bold : FontWeight.w500,
                                      fontSize: 14,
                                      color: diaTextColor,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              // Lista de Eventos no dia
                              Expanded(
                                child: eventosDoDia.isEmpty
                                    ? const SizedBox()
                                    : ListView.builder(
                                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                                        itemCount: eventosDoDia.length,
                                        itemBuilder: (context, i) {
                                          final evento = eventosDoDia[i];
                                          
                                          // Usa a cor "Bright Gold" (mesmo tom do título da AppBar)
                                          final eventColor = Theme.of(context).appBarTheme.titleTextStyle?.color ?? Colors.amber;
                                          
                                          return InkWell(
                                            onTap: () => _mostrarDetalhesEvento(evento),
                                            child: Container(
                                              margin: const EdgeInsets.only(bottom: 2),
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: eventColor,
                                                borderRadius: BorderRadius.circular(4), // Bordas mais sutis (estilo etiqueta Google)
                                              ),
                                              child: Text(
                                                evento.nomeEvento,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black87, // Cor escura fixa pra contrastar com o brilho
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.start,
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
              );
            },
          ),
        ),
      ),
    ],
  ),
);
}
}
