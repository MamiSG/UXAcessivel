// lib/main.dart
// UXAcessível v2.2 - Implementação corrigida e completa
// Autora: Liz (TCC) - Ajustes e correções: ChatGPT
// Execução: flutter run

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vibration/vibration.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Na web, o Flutter só cria a árvore de acessibilidade depois de um clique em
  // "Enable accessibility". Aqui ela é ligada desde o início, para leitores de tela.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  await initializeDateFormatting('pt_BR', null);
  Intl.defaultLocale = 'pt_BR';
  runApp(UXAcessivelApp());
}

/* -------------------------
   MODELS
   ------------------------- */

class TestResult {
  final String id;
  final String version; // convencional / acessivel
  final int timeMs;
  final int errors;
  final int satisfaction; // 1..5
  final String note;
  final String timestamp;

  TestResult({
    required this.id,
    required this.version,
    required this.timeMs,
    required this.errors,
    required this.satisfaction,
    required this.note,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'version': version,
        'timeMs': timeMs,
        'errors': errors,
        'satisfaction': satisfaction,
        'note': note,
        'timestamp': timestamp,
      };

  static TestResult fromJson(Map<String, dynamic> m) => TestResult(
        id: m['id'] ?? '',
        version: m['version'] ?? '',
        timeMs: m['timeMs'] ?? 0,
        errors: m['errors'] ?? 0,
        satisfaction: m['satisfaction'] ?? 3,
        note: m['note'] ?? '',
        timestamp: m['timestamp'] ?? '',
      );
}

class AccessibilitySettings {
  double fontSize; // multiplier (0.8 - 2.0)
  bool highContrast;
  bool tts;
  bool sound;
  bool vibration;
  bool scanMode;
  int scanIntervalMs;

  AccessibilitySettings({
    this.fontSize = 1.0,
    this.highContrast = false,
    this.tts = false,
    this.sound = true,
    this.vibration = true,
    this.scanMode = false,
    this.scanIntervalMs = 1500,
  });

  Map<String, dynamic> toJson() => {
        'fontSize': fontSize,
        'highContrast': highContrast,
        'tts': tts,
        'sound': sound,
        'vibration': vibration,
        'scanMode': scanMode,
        'scanIntervalMs': scanIntervalMs,
      };

  static AccessibilitySettings fromJson(Map<String, dynamic> m) => AccessibilitySettings(
        fontSize: (m['fontSize'] ?? 1.0).toDouble(),
        highContrast: m['highContrast'] ?? false,
        tts: m['tts'] ?? false,
        sound: m['sound'] ?? true,
        vibration: m['vibration'] ?? true,
        scanMode: m['scanMode'] ?? false,
        scanIntervalMs: (m['scanIntervalMs'] ?? 1500) as int,
      );
}

/* -------------------------
   APP
   ------------------------- */

class UXAcessivelApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UXAcessível v2.2',
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo)),
      home: HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/* -------------------------
   HOME PAGE
   ------------------------- */

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<TestResult> _history = [];
  AccessibilitySettings settings = AccessibilitySettings();
  final FlutterTts _tts = FlutterTts();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadAll();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('pt-BR');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
    } catch (e) {
      // ignore TTS init errors on platforms without TTS
    }
  }

  Future<void> _speak(String text) async {
    if (settings.tts) {
      try {
        await _tts.stop();
        await _tts.speak(text);
      } catch (e) {
        // ignore
      }
    }
  }

  Future<void> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('results') ?? [];
    final cfg = prefs.getString('accessibility_settings');
    setState(() {
      _history = raw.map((s) => TestResult.fromJson(jsonDecode(s))).toList();
      if (cfg != null) {
        try {
          settings = AccessibilitySettings.fromJson(jsonDecode(cfg));
        } catch (e) {
          settings = AccessibilitySettings();
        }
      }
      _loading = false;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accessibility_settings', jsonEncode(settings.toJson()));
  }

  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('results');
    setState(() => _history = []);
  }

  Future<void> _onTestComplete(TestResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('results') ?? [];
    raw.insert(0, jsonEncode(result.toJson()));
    await prefs.setStringList('results', raw);
    await _loadAll();
    // show results page
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultsPage(history: _history)));
  }

  Future<void> _exportHistory() async {
    if (_history.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nenhum resultado para exportar.')));
      return;
    }
    final jsonData = jsonEncode(_history.map((r) => r.toJson()).toList());
    final csv = _history
        .map((r) => '"${r.timestamp}","${r.version}",${r.timeMs},${r.errors},${r.satisfaction},"${r.note.replaceAll('"', "'")}"')
        .join('\n');
    final combined = 'JSON:\n$jsonData\n\nCSV:\n$csv';
    await Clipboard.setData(ClipboardData(text: combined));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Histórico copiado! Cole no Notas/Excel.')));
    _speak('Histórico exportado para área de transferência');
  }

  void _startTest(String version) async {
    _speak('Iniciando teste na versão ${version == 'acessivel' ? 'acessível' : 'convencional'}');
    final result = await Navigator.of(context).push<TestResult>(
      MaterialPageRoute(
        builder: (_) => TaskScreen(
          version: version,
          settings: settings,
          onSpeak: (t) => _speak(t),
          onVibrate: () async {
            if (settings.vibration) {
              try {
                if (await Vibration.hasVibrator() ?? false) Vibration.vibrate(duration: 40);
              } catch (e) {}
            }
          },
        ),
      ),
    );

    if (result != null) {
      await _onTestComplete(result);
    }
  }

  Widget _buildSettingsCard() {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Configurações de Acessibilidade', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Row(children: [
            Text('Tamanho do texto:'),
            Expanded(
              child: Slider(
                min: 0.8,
                max: 2.0,
                divisions: 12,
                value: settings.fontSize,
                onChanged: (v) {
                  setState(() => settings.fontSize = v);
                  _saveSettings();
                },
              ),
            ),
            Text('${(settings.fontSize * 100).round()}%'),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Alto contraste'),
            Switch(value: settings.highContrast, onChanged: (v) {
              setState(() => settings.highContrast = v);
              _saveSettings();
            }),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text('Leitura de instruções (TTS)')),
            Switch(value: settings.tts, onChanged: (v) {
              setState(() => settings.tts = v);
              _saveSettings();
            }),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Som'),
            Switch(value: settings.sound, onChanged: (v) {
              setState(() => settings.sound = v);
              _saveSettings();
            }),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Vibração'),
            Switch(value: settings.vibration, onChanged: (v) {
              setState(() => settings.vibration = v);
              _saveSettings();
            }),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text('Modo Varredura (Scan Mode)')),
            Switch(value: settings.scanMode, onChanged: (v) {
              setState(() => settings.scanMode = v);
              _saveSettings();
            }),
          ]),
          if (settings.scanMode)
            Row(children: [
              Text('Intervalo (ms):'),
              Expanded(
                child: Slider(
                  min: 800,
                  max: 3000,
                  divisions: 11,
                  value: settings.scanIntervalMs.toDouble(),
                  onChanged: (v) {
                    setState(() => settings.scanIntervalMs = v.round());
                    _saveSettings();
                  },
                ),
              ),
              Text("${settings.scanIntervalMs}"),
            ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = settings.highContrast ? ThemeData(brightness: Brightness.dark) : Theme.of(context);
    final fontScale = settings.fontSize;
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: Text('UXAcessível v2.2')),
        body: Padding(
          padding: const EdgeInsets.all(12.0),
          child: _loading
              ? Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Text(
                      'Teste experimental: marque 3 tarefas como concluídas.\nCompare a interface convencional com a acessível.',
                      style: TextStyle(fontSize: 16 * fontScale),
                    ),
                    if (kIsWeb) ...[
                      SizedBox(height: 12),
                      Semantics(
                        container: true,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.amber.shade700, width: 2),
                          ),
                          child: Text(
                            'Você está na versão web. A leitura em voz e a vibração podem não funcionar aqui. '
                            'A vibração depende de um recurso que o Safari e os navegadores do iPhone não oferecem, '
                            'e computadores não têm motor de vibração. A voz usa as vozes instaladas no seu sistema, '
                            'que mudam de aparelho para aparelho, e o navegador só libera o som depois que você toca na página. '
                            'Para a experiência completa, use o app no Android.',
                            style: TextStyle(fontSize: 14 * fontScale, color: Colors.black87),
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 12),
                    ElevatedButton(onPressed: () => _startTest('convencional'), child: Text('Iniciar - Interface Convencional', style: TextStyle(fontSize: 16 * fontScale))),
                    SizedBox(height: 8),
                    ElevatedButton(onPressed: () => _startTest('acessivel'), child: Text('Iniciar - Interface Acessível', style: TextStyle(fontSize: 16 * fontScale))),
                    SizedBox(height: 12),
                    _buildSettingsCard(),
                    SizedBox(height: 8),
                    ElevatedButton.icon(onPressed: _exportHistory, icon: Icon(Icons.share), label: Text('Exportar Histórico')),
                    Divider(),
                    ListTile(
                      title: Text('Histórico de resultados', style: TextStyle(fontSize: 16 * fontScale)),
                      trailing: IconButton(icon: Icon(Icons.delete_forever), tooltip: 'Limpar histórico', onPressed: () {
                        showDialog(context: context, builder: (_) => AlertDialog(
                          title: Text('Apagar histórico?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancelar')),
                            TextButton(onPressed: () { _clearHistory(); Navigator.pop(context); }, child: Text('Apagar')),
                          ],
                        ));
                      }),
                    ),
                    Expanded(
                      child: _history.isEmpty
                          ? Center(child: Text('Nenhum resultado ainda.', style: TextStyle(fontSize: 16 * fontScale)))
                          : ListView.builder(
                              itemCount: _history.length,
                              itemBuilder: (_, i) {
                                final r = _history[i];
                                return Card(
                                  margin: EdgeInsets.symmetric(vertical: 6),
                                  child: ListTile(
                                    title: Text('${r.version.toUpperCase()} • ${r.timeMs} ms', style: TextStyle(fontSize: 14 * fontScale)),
                                    subtitle: Text('Erros: ${r.errors} • Sat: ${r.satisfaction} • ${r.timestamp}', style: TextStyle(fontSize: 12 * fontScale)),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/* -------------------------
   TASK SCREEN
   ------------------------- */

class TaskScreen extends StatefulWidget {
  final String version;
  final AccessibilitySettings settings;
  final Future<void> Function() onVibrate;
  final void Function(String) onSpeak;

  TaskScreen({
    required this.version,
    required this.settings,
    required this.onVibrate,
    required this.onSpeak,
  });

  @override
  _TaskScreenState createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final List<String> tasks = ['Ligar para médico', 'Comprar pão', 'Enviar e-mail'];
  late List<bool> completed;
  late Stopwatch stopwatch;
  int errors = 0;
  bool started = false;

  // scan/focus
  List<FocusNode> _focusNodes = [];
  int scanIndex = -1;
  bool _scanActive = true;
  Timer? _scanTimer;
  Timer? _liveTimer;

  @override
  void initState() {
    super.initState();
    completed = List.filled(tasks.length, false);
    stopwatch = Stopwatch();
    for (int i = 0; i < tasks.length; i++) {
      _focusNodes.add(FocusNode());
    }
    // start live timer to update elapsed time in UI
    _startLiveTimer();
    // start scan mode if enabled
    if (widget.settings.scanMode) _startScanMode();
    // auto-start stopwatch a bit later
    Future.microtask(() {
      setState(() {
        started = true;
        stopwatch.start();
      });
    });
  }

  void _startLiveTimer() {
    _liveTimer = Timer.periodic(Duration(milliseconds: 50), (_) {
      if (mounted) setState(() {});
    });
  }

  void _startScanMode() {
    _scanActive = true;
    scanIndex = 0;
    _focusNodes[scanIndex].requestFocus();
    widget.onSpeak('Modo varredura ativado');
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(Duration(milliseconds: widget.settings.scanIntervalMs), (_) {
      if (!_scanActive) return;
      scanIndex = (scanIndex + 1) % tasks.length;
      if (mounted) {
        _focusNodes[scanIndex].requestFocus();
        widget.onSpeak('Foco em: ${tasks[scanIndex]}');
      }
    });
  }

  void _toggleScan() {
    setState(() => _scanActive = !_scanActive);
    if (_scanActive) {
      _startScanMode();
    } else {
      _scanTimer?.cancel();
      widget.onSpeak('Varredura pausada');
    }
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _liveTimer?.cancel();
    for (final n in _focusNodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _registerOutsideTap() {
    setState(() {
      errors += 1;
    });
    widget.onSpeak('Erro: toque fora dos itens');
    widget.onVibrate();
  }

  Future<void> _toggleTask(int idx) async {
    if (!started) {
      stopwatch.start();
      started = true;
    }
    setState(() {
      completed[idx] = !completed[idx];
    });
    // feedback
    widget.onSpeak(completed[idx] ? 'Tarefa marcada' : 'Tarefa desmarcada');
    await widget.onVibrate();

    if (completed.every((c) => c)) {
      stopwatch.stop();
      await _confirmEnd();
    }
  }

  Future<void> _confirmEnd() async {
    final confirm = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
              title: Text('Confirmar término'),
              content: Text('Deseja finalizar o teste?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Não')),
                TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Sim')),
              ],
            ));
    if (confirm == true) {
      await _showSatisfactionForm();
    } else {
      // resume scan if was active
      if (widget.settings.scanMode && _scanActive) _startScanMode();
    }
  }

  Future<void> _showSatisfactionForm() async {
    final timeMs = stopwatch.elapsedMilliseconds;
    final sat = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SatisfactionDialog(
        fontScale: widget.settings.fontSize,
        onSpeak: widget.onSpeak,
      ),
    );

    final result = TestResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      version: widget.version,
      timeMs: timeMs,
      errors: errors,
      satisfaction: sat ?? 3,
      note: '', // could capture optional comment
      timestamp: DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
    );

    Navigator.of(context).pop(result);
  }

  Widget _conventionalItem(int idx, double fontScale) {
    return Semantics(
      label: tasks[idx],
      hint: 'Toque para marcar como ${completed[idx] ? 'concluída' : 'pendente'}',
      button: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: Checkbox(
                value: completed[idx],
                onChanged: (_) => _toggleTask(idx),
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
            ),
            SizedBox(width: 12),
            Expanded(child: Text(tasks[idx], style: TextStyle(fontSize: 18 * fontScale, fontWeight: FontWeight.w500))),
          ],
        ),
      ),
    );
  }

  Widget _accessibleItem(int idx, double fontScale) {
    final node = _focusNodes[idx];
    return FocusTraversalGroup(
      child: Semantics(
        label: tasks[idx],
        hint: 'Toque uma vez para marcar',
        button: true,
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Focus(
            focusNode: node,
            // Enter, Espaço e Select marcam a tarefa focada (teclado e acionadores físicos)
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent &&
                  (event.logicalKey == LogicalKeyboardKey.enter ||
                      event.logicalKey == LogicalKeyboardKey.numpadEnter ||
                      event.logicalKey == LogicalKeyboardKey.space ||
                      event.logicalKey == LogicalKeyboardKey.select)) {
                _toggleTask(idx);
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: Builder(builder: (ctx) {
              final hasFocus = Focus.of(ctx).hasFocus || (widget.settings.scanMode && _scanActive && scanIndex == idx);
              return SizedBox(
                height: 72,
                width: double.infinity,
                // O foco fica no Focus acima (borda amarela); o botão não vira uma segunda parada do Tab
                child: ExcludeFocus(
                  child: ElevatedButton(
                  onPressed: () => _toggleTask(idx),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 72),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    elevation: hasFocus ? 8 : 2,
                    backgroundColor: completed[idx] ? Colors.green : null,
                    // Texto preto sobre o verde mantém contraste acima de 7:1 (WCAG 1.4.6)
                    foregroundColor: completed[idx] ? Colors.black : null,
                    side: hasFocus ? BorderSide(color: Colors.amber, width: 4) : null,
                  ),
                  child: Row(children: [
                    Icon(completed[idx] ? Icons.check_box : Icons.check_box_outline_blank, size: 32, semanticLabel: completed[idx] ? 'Concluída' : 'Pendente'),
                    SizedBox(width: 16),
                    Expanded(child: Text(tasks[idx], style: TextStyle(fontSize: 20 * fontScale, fontWeight: FontWeight.bold))),
                  ]),
                ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fontScale = widget.settings.fontSize;
    final highContrast = widget.settings.highContrast;
    final theme = highContrast ? ThemeData(brightness: Brightness.dark) : Theme.of(context);
    final elapsedSeconds = stopwatch.elapsedMilliseconds ~/ 1000;

    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Teste - ${widget.version == 'acessivel' ? 'Acessível' : 'Convencional'}'),
          actions: [
            if (widget.settings.scanMode)
              IconButton(
                icon: Icon(_scanActive ? Icons.pause : Icons.play_arrow),
                tooltip: _scanActive ? 'Pausar Varredura' : 'Retomar Varredura',
                onPressed: () {
                  setState(() => _scanActive = !_scanActive);
                  if (_scanActive) {
                    _startScanMode();
                  } else {
                    _scanTimer?.cancel();
                    widget.onSpeak('Varredura pausada');
                  }
                },
              ),
          ],
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapDown: (_) => _registerOutsideTap(),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(children: [
                Semantics(
                  header: true,
                  child: Text('👆 Marque as 3 tarefas abaixo', style: TextStyle(fontSize: 20 * fontScale, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                ),
                SizedBox(height: 20),
                Expanded(
                    child: FocusTraversalGroup(
                  child: SingleChildScrollView(
                    child: Column(
                      children: List.generate(tasks.length, (i) {
                        return widget.version == 'convencional' ? _conventionalItem(i, fontScale) : _accessibleItem(i, fontScale);
                      }),
                    ),
                  ),
                )),
                Card(
                  margin: EdgeInsets.only(top: 12),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      Text('⏱️ Tempo: ${elapsedSeconds}s', style: TextStyle(fontSize: 18 * fontScale)),
                      Text('❌ Erros: $errors', style: TextStyle(fontSize: 18 * fontScale, color: Colors.red)),
                    ]),
                  ),
                ),
                SizedBox(height: 12),
                Text('💡 Dica: ative Switch Access / Voice Control no seu dispositivo para testar a navegação assistiva.', style: TextStyle(fontSize: 14 * fontScale, color: Colors.orange)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/* -------------------------
   SATISFACTION DIALOG
   ------------------------- */

class SatisfactionDialog extends StatefulWidget {
  final double fontScale;
  final void Function(String)? onSpeak;
  SatisfactionDialog({this.fontScale = 1.0, this.onSpeak});

  @override
  _SatisfactionDialogState createState() => _SatisfactionDialogState();
}

class _SatisfactionDialogState extends State<SatisfactionDialog> {
  int _rating = 3;
  TextEditingController _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.onSpeak?.call('Avalie a experiência: 1 difícil até 5 muito fácil');
  }

  @override
  Widget build(BuildContext context) {
    final fontScale = widget.fontScale;
    return AlertDialog(
      title: Text('Avaliação da experiência'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Quão fácil foi completar a tarefa? (1 difícil — 5 fácil)', style: TextStyle(fontSize: 14 * fontScale)),
        SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) {
          return IconButton(
            icon: Icon(i < _rating ? Icons.star : Icons.star_border),
            color: Colors.amber,
            onPressed: () => setState(() => _rating = i + 1),
          );
        })),
        SizedBox(height: 8),
        TextField(controller: _ctrl, decoration: InputDecoration(labelText: 'Comentário (opcional)', border: OutlineInputBorder()), minLines: 1, maxLines: 3),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(_rating), child: Text('Enviar')),
      ],
    );
  }
}

/* -------------------------
   RESULTS PAGE
   ------------------------- */

class ResultsPage extends StatelessWidget {
  final List<TestResult> history;
  ResultsPage({required this.history});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Resultados')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: history.isEmpty
            ? Center(child: Text('Nenhum resultado registrado.'))
            : ListView.builder(
                itemCount: history.length,
                itemBuilder: (_, i) {
                  final r = history[i];
                  return Card(
                    child: ListTile(
                      title: Text('${r.version.toUpperCase()} • ${r.timeMs} ms'),
                      subtitle: Text('Erros: ${r.errors} • Sat: ${r.satisfaction}'),
                      trailing: Text(r.timestamp),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
