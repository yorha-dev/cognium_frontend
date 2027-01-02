import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:cognium_frontend/config.dart';
import 'package:cognium_frontend/services.dart';
import 'package:cognium_frontend/chat_controller.dart';
import 'package:cognium_frontend/error/error_handler.dart';
import 'package:cognium_frontend/themes/theme_manager.dart';
import 'package:cognium_frontend/widgets/tui.dart';

bool isValidHttpUrl(String value) {
  final trimmed = value.trim();

  if (trimmed.isEmpty || RegExp(r'\s').hasMatch(trimmed)) return false;

  final uri = Uri.tryParse(trimmed);

  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty;
}

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  final ErrorHandler errorHandler = ErrorHandler();

  ConfigParams config = ConfigParams(
    sysPrt:
        'You are an Artificial inteligence assistant built to answer in the question`s language.',
    llmProvider: 'llamacpp',
    llmModel: '',
    embdModel: '',
    diffusionModel: '',
    temp: 0.8,
    maxTokens: -1,
    topK: 40,
    topP: 0.95,
    minP: 0.05,
    sttModel: '',
    ttsModel: '',
    voice: '',
    ttsSpeed: 1.0,
  );

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  int _configRevision = 0;

  final List<String> llmProviders = [];
  final List<dynamic> embdModels = [];
  final List<dynamic> diffusionModels = [];
  final List<dynamic> ttsModels = [];
  final List<dynamic> sttModels = [];

  final List<dynamic> voices = [];

  final List<Map<String, Map>> mcpServers = [];

  @override
  void initState() {
    super.initState();

    initConfig();
    getLlmProviders();
    getEmbdModels();
    getDiffusionModels();
    getTTSModels();
    getVoices();
    getSTTModels();
    getMCPServers();
  }

  Future<void> initConfig() async {
    try {
      final fetchedCfg = await fetchData('/config', 'GET') as Map;

      if (!fetchedCfg.containsKey('detail')) {
        config.sysPrt = fetchedCfg['sys_prt'];
        final llmProvider = fetchedCfg['llm_provider'];
        config.llmProvider = llmProvider is String && llmProvider.isNotEmpty
            ? llmProvider
            : 'llamacpp';
        final providers = fetchedCfg['llm_providers'];
        if (providers is Map) {
          final openai = providers['openai'];
          if (openai is Map && openai['base_url'] is String) {
            final baseUrl = (openai['base_url'] as String).trim();
            if (baseUrl.isNotEmpty) config.llmServerUrl = baseUrl;
          }
        }
        config.llmModel = fetchedCfg['llm_model'];
        config.embdModel = fetchedCfg['embedding_model'];
        config.diffusionModel = fetchedCfg['diffusion_model'];
        config.temp = fetchedCfg['temp'];
        config.maxTokens = fetchedCfg['max_tokens'];
        config.topK = fetchedCfg['top_k'];
        config.topP = fetchedCfg['top_p'];
        config.minP = fetchedCfg['min_p'];
        config.sttModel = fetchedCfg['stt_model'];
        config.ttsModel = fetchedCfg['tts_model'];
        config.voice = fetchedCfg['voice'];
        config.ttsSpeed = fetchedCfg['tts_speed'];

        if (!mounted) return;

        setState(() {
          _configRevision++;
        });
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage:
              "An error has ocurred while retrieving configuration data.",
          source: 'initConfig',
        ),
      );
    }
  }

  Future<void> saveCfg() async {
    try {
      await fetchData('/config', 'POST', data: config.toJson()) as Map;

      if (!mounted) return;

      await Provider.of<ChatController>(context, listen: false).loadLlmModels();
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while saving configuration data.",
          source: 'saveCfg',
        ),
      );
    }
  }

  Future<void> getLlmProviders() async {
    try {
      final result = await fetchData('/models/providers/Text', 'GET');

      if (result is Map && result['providers'] is List) {
        if (!mounted) return;

        setState(() {
          llmProviders
            ..clear()
            ..addAll(
              (result['providers'] as List)
                  .map((provider) => provider.toString())
                  .toList(growable: false),
            );
        });
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while retrieving LLM providers.",
          source: 'getLlmProviders',
        ),
      );
    }
  }

  Future<void> getEmbdModels() async {
    try {
      final result = await fetchData("/models/Embedding", 'GET');

      if (result is Map && result.containsKey('models')) {
        setState(() => embdModels.addAll(result['models']));
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage:
              "An error has ocurred while retrieving Embedding models.",
          source: 'getEmbdModels',
        ),
      );
    }
  }

  Future<void> getDiffusionModels() async {
    try {
      final result = await fetchData('/models/Image', 'GET');

      if (result is Map && result.containsKey('models')) {
        setState(() => diffusionModels.addAll(result['models']));
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage:
              "An error has ocurred while retrieving diffusion models.",
          source: 'getDiffusionModels',
        ),
      );
    }
  }

  Future<void> getTTSModels() async {
    try {
      final result = await fetchData('/tts/models', 'GET');

      if (result is Map && result.containsKey('models')) {
        setState(() => ttsModels.addAll(result['models']));
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while retrieving TTS models.",
          source: 'getTTSModels',
        ),
      );
    }
  }

  Future<void> getSTTModels() async {
    try {
      final result = await fetchData('/stt/models', 'GET');

      if (result is Map && result.containsKey('models')) {
        setState(() => sttModels.addAll(result['models']));
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while retrieving STT models.",
          source: 'getSTTModels',
        ),
      );
    }
  }

  Future<void> getVoices() async {
    try {
      final result = await fetchData('/voices', 'GET');

      if (result is Map && result.containsKey('voices')) {
        setState(() => voices.addAll(result['voices']));
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while retrieving voice options.",
          source: 'getVoices',
        ),
      );
    }
  }

  Future<void> getMCPServers() async {
    try {
      final result = await fetchData('/mcp', 'GET');

      if (result is Map && result.containsKey('mcpServers')) {
        setState(() => mcpServers.addAll(result['mcpServers']));
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage:
              "An error has ocurred while retrieving MCP configuration data.",
          source: 'getMCPServers',
        ),
      );
    }
  }

  Widget _numberField(
    BuildContext context, {
    required String label,
    required String hint,
    required String initialValue,
    required int maxLength,
    required TextInputType keyboardType,
    required List<TextInputFormatter> inputFormatters,
    required ValueChanged<String> onChanged,
  }) {
    final cs = Theme.of(context).colorScheme;

    return _FieldBlock(
      label: label,
      child: TextFormField(
        maxLength: maxLength,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        initialValue: initialValue,
        onChanged: onChanged,
        style: TextStyle(color: cs.onSurface, fontSize: 13),
        decoration: tuiInputDecoration(context, hintText: hint, dense: true),
      ),
    );
  }

  Widget _buildIntroPanel(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return TuiPanel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(width: 3, height: 38, color: cs.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TuiLabel(
                  'CONFIGURATION MATRIX',
                  size: 11,
                  color: cs.onSurface,
                  weight: FontWeight.w700,
                ),
                const SizedBox(height: 4),
                Text(
                  'Model, sampling, audio and MCP settings for the local Cognium runtime.',
                  style: TextStyle(
                    color: TuiColors.muted(context),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveBar(BuildContext context, bool compact) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 24,
        vertical: 10,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1060),
          child: Row(
            children: [
              if (!compact)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TuiLabel(
                        'LOCAL CONFIGURATION',
                        size: 9,
                        color: TuiColors.muted(context),
                      ),
                      const SizedBox(height: 2),
                      TuiLabel(
                        'CHANGES APPLY AFTER SAVING',
                        size: 8,
                        color: TuiColors.faint(context),
                      ),
                    ],
                  ),
                )
              else
                const Spacer(),
              TuiButton(
                label: 'SAVE SETTINGS',
                icon: Icons.save,
                active: true,
                onTap: () {
                  if (_formKey.currentState?.validate() == false) return;
                  saveCfg();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmRemoveMcpServer(
    BuildContext context,
    int index,
    String? serverName,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final cs = Theme.of(dialogContext).colorScheme;

        return TuiDialog(
          title: 'REMOVE MCP SERVER',
          subtitle: 'MCP // ENDPOINT REGISTRY',
          maxWidth: 420,
          actions: [
            TuiButton(
              label: 'NO',
              dense: true,
              onTap: () => Navigator.of(dialogContext).pop(),
            ),
            TuiButton(
              label: 'YES',
              icon: Icons.delete_outline,
              dense: true,
              active: true,
              onTap: () {
                if (serverName == null) return;

                fetchData('/mcp', 'DELETE', data: {'server_name': serverName});

                if (!context.mounted) return;

                setState(() {
                  mcpServers.removeAt(index);
                });

                Navigator.of(dialogContext).pop();
              },
            ),
          ],
          child: Text(
            'Do you want to remove ${serverName ?? ''}?',
            style: TextStyle(color: cs.onSurface, fontSize: 13, height: 1.5),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context, listen: true);
    final cs = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 760;
    final horizontal = compact ? 12.0 : 24.0;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontal,
              horizontal,
              horizontal,
              32,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1060),
                child: Form(
                  key: _formKey,
                  child: Column(
                    key: ValueKey(_configRevision),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildIntroPanel(context),
                      const SizedBox(height: 14),
                      _ConfigSection(
                        title: 'GENERAL',
                        subtitle: 'APPEARANCE & SYSTEM PROMPT',
                        icon: Icons.tune,
                        initiallyExpanded: true,
                        children: [
                          _FieldBlock(
                            label: 'APPEARANCE',
                            child: _ThemeModeSelector(
                              themeManager: themeManager,
                              onChanged: (mode) {
                                setState(() {
                                  themeManager.setMode(mode);
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 18),
                          _FieldBlock(
                            label: 'SYSTEM PROMPT',
                            child: TextFormField(
                              maxLines: 5,
                              initialValue: config.sysPrt.trim(),
                              onChanged: (v) => config.sysPrt = v,
                              style: TextStyle(
                                color: cs.onSurface,
                                fontSize: 13,
                                height: 1.4,
                              ),
                              decoration: tuiInputDecoration(
                                context,
                                hintText: 'Define the assistant behavior...',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ConfigSection(
                        title: 'MODELS',
                        subtitle: 'TEXT, EMBEDDING & DIFFUSION',
                        icon: Icons.memory,
                        initiallyExpanded: true,
                        children: [
                          _LlmProviderSelector(
                            provider: config.llmProvider.isNotEmpty
                                ? config.llmProvider
                                : 'NONE',
                            providers: llmProviders,
                            onProviderSelected: (value) {
                              setState(() {
                                config.llmProvider = value;
                                config.llmModel = '';
                              });
                            },
                            showServerUrl: config.llmProvider == 'openai',
                            serverUrl: config.llmServerUrl,
                            onServerUrlChanged: (value) {
                              config.llmServerUrl = value;
                            },
                          ),
                          const SizedBox(height: 10),
                          _ModelSelectorRow(
                            icon: Icons.scatter_plot,
                            label: 'EMBEDDING MODEL',
                            value: config.embdModel.isNotEmpty
                                ? config.embdModel
                                : 'NONE',
                            items: embdModels
                                .map((e) => e.toString())
                                .toList(growable: false),
                            onSelected: (value) {
                              setState(() => config.embdModel = value);
                            },
                          ),
                          const SizedBox(height: 10),
                          _ModelSelectorRow(
                            icon: Icons.gradient,
                            label: 'DIFFUSION MODEL',
                            value: config.diffusionModel.isNotEmpty
                                ? config.diffusionModel
                                : 'NONE',
                            items: diffusionModels
                                .map((e) => e.toString())
                                .toList(growable: false),
                            onSelected: (value) {
                              setState(() => config.diffusionModel = value);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ConfigSection(
                        title: 'SAMPLING',
                        subtitle: 'GENERATION PARAMETERS',
                        icon: Icons.speed,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth >= 820
                                  ? 3
                                  : constraints.maxWidth >= 500
                                  ? 2
                                  : 1;
                              const gap = 12.0;
                              final fieldWidth =
                                  (constraints.maxWidth - gap * (columns - 1)) /
                                  columns;

                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _numberField(
                                      context,
                                      label: 'TEMPERATURE',
                                      hint: '0.0 - 2.0',
                                      initialValue: config.temp.toString(),
                                      maxLength: 4,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d*'),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        config.temp =
                                            double.tryParse(v) ?? config.temp;
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _numberField(
                                      context,
                                      label: 'MAX TOKENS',
                                      hint: '-1 = UNLIMITED',
                                      initialValue: config.maxTokens.toString(),
                                      maxLength: 5,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^[+-]?\d*'),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        config.maxTokens =
                                            int.tryParse(v) ?? config.maxTokens;
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _numberField(
                                      context,
                                      label: 'TOP K',
                                      hint: '40',
                                      initialValue: config.topK.toString(),
                                      maxLength: 3,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      onChanged: (v) {
                                        config.topK =
                                            int.tryParse(v) ?? config.topK;
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _numberField(
                                      context,
                                      label: 'TOP P',
                                      hint: '0.00 - 1.00',
                                      initialValue: config.topP.toString(),
                                      maxLength: 4,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d*'),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        config.topP =
                                            double.tryParse(v) ?? config.topP;
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _numberField(
                                      context,
                                      label: 'MIN P',
                                      hint: '0.00 - 1.00',
                                      initialValue: config.minP.toString(),
                                      maxLength: 4,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d*'),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        config.minP =
                                            double.tryParse(v) ?? config.minP;
                                      },
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ConfigSection(
                        title: 'TEXT TO SPEECH',
                        subtitle: 'VOICE SYNTHESIS',
                        icon: Icons.graphic_eq,
                        children: [
                          _ModelSelectorRow(
                            icon: Icons.graphic_eq,
                            label: 'TTS MODEL',
                            value: config.ttsModel != ''
                                ? config.ttsModel
                                : (ttsModels.firstOrNull ?? 'None').toString(),
                            items: ttsModels
                                .map((e) => e.toString())
                                .toList(growable: false),
                            onSelected: (value) {
                              setState(() => config.ttsModel = value);
                            },
                          ),
                          const SizedBox(height: 10),
                          _ModelSelectorRow(
                            icon: Icons.record_voice_over,
                            label: 'VOICE',
                            value: config.voice != ''
                                ? config.voice
                                : 'Default',
                            items: voices
                                .map((e) => e.toString())
                                .toList(growable: false),
                            onSelected: (value) {
                              setState(() => config.voice = value);
                            },
                          ),
                          const SizedBox(height: 10),
                          _FieldBlock(
                            label: 'VOICE SPEED',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TuiLabel(
                                        'Controls the speed of generated audio',
                                        size: 9,
                                        color: TuiColors.faint(context),
                                        uppercase: false,
                                      ),
                                    ),
                                    TuiLabel(
                                      '${config.ttsSpeed.toStringAsFixed(1)}x',
                                      size: 10,
                                      color: cs.primary,
                                    ),
                                  ],
                                ),
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 2,
                                    activeTrackColor: cs.primary,
                                    inactiveTrackColor: cs.outlineVariant,
                                    thumbColor: cs.primary,
                                    overlayColor: Colors.transparent,
                                  ),
                                  child: Slider(
                                    min: 0.5,
                                    max: 2.0,
                                    divisions: 15,
                                    value: config.ttsSpeed,
                                    label:
                                        '${config.ttsSpeed.toStringAsFixed(1)}x',
                                    onChanged: (value) {
                                      setState(() {
                                        config.ttsSpeed = value;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ConfigSection(
                        title: 'SPEECH TO TEXT',
                        subtitle: 'VOICE TRANSCRIPTION',
                        icon: Icons.mic_none,
                        children: [
                          _ModelSelectorRow(
                            icon: Icons.mic_none,
                            label: 'STT MODEL',
                            value: config.sttModel != ''
                                ? config.sttModel
                                : 'None',
                            items: sttModels
                                .map((e) => e.toString())
                                .toList(growable: false),
                            onSelected: (value) {
                              setState(() => config.sttModel = value);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ConfigSection(
                        title: 'MCP SERVERS',
                        subtitle: 'MODEL CONTEXT PROTOCOL',
                        icon: Icons.cable,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TuiLabel(
                                  'REGISTERED ENDPOINTS',
                                  size: 9,
                                  color: TuiColors.faint(context),
                                ),
                              ),
                              TuiButton(
                                label: 'ADD SERVER',
                                icon: Icons.add,
                                dense: true,
                                active: true,
                                onTap: () => _mcpServerDialog(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (mcpServers.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: TuiColors.inputFill(context),
                                border: Border.all(color: cs.outlineVariant),
                              ),
                              child: TuiLabel(
                                'NO MCP SERVERS CONFIGURED',
                                size: 9,
                                color: TuiColors.faint(context),
                              ),
                            )
                          else
                            for (
                              var index = 0;
                              index < mcpServers.length;
                              index++
                            )
                              Padding(
                                padding: EdgeInsets.only(
                                  top: index == 0 ? 0 : 10,
                                ),
                                child: _buildMcpServerRow(
                                  context,
                                  index,
                                  mcpServers[index],
                                ),
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _buildSaveBar(context, compact),
      ],
    );
  }

  Widget _buildMcpServerRow(
    BuildContext context,
    int index,
    Map<String, Map> server,
  ) {
    final cs = Theme.of(context).colorScheme;
    final serverName = server.keys.firstOrNull;
    final details = serverName == null ? null : server[serverName];
    final command = details?['command']?.toString() ?? '';
    final script = details?['script']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: TuiColors.inputFill(context),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: TuiColors.softAccent(context, 0.08),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Icon(Icons.dns, size: 17, color: cs.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  serverName ?? 'Unnamed server',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$command  $script',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: TuiColors.faint(context),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TuiIconButton(
            icon: Icons.edit,
            tooltip: 'Edit MCP server',
            dense: true,
            size: 32,
            onTap: () => _mcpServerDialog(
              context,
              serverName: serverName ?? '',
              command: command,
              script: script,
            ),
          ),
          const SizedBox(width: 6),
          TuiIconButton(
            icon: Icons.delete_outline,
            tooltip: 'Remove MCP server',
            dense: true,
            size: 32,
            onTap: () => _confirmRemoveMcpServer(context, index, serverName),
          ),
        ],
      ),
    );
  }

  void _mcpServerDialog(
    BuildContext context, {
    String? serverName,
    String? command,
    String? script,
  }) {
    final serverNameController = TextEditingController();
    final commandController = TextEditingController();
    final scriptController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    serverNameController.text = serverName ?? '';
    commandController.text = command ?? '';
    scriptController.text = script ?? '';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return TuiDialog(
          title: serverName == null ? "ADD MCP SERVER" : "EDIT MCP SERVER",
          subtitle: 'MCP // ENDPOINT REGISTRY',
          maxWidth: 540,
          actions: [
            TuiButton(
              label: 'CANCEL',
              dense: true,
              onTap: () => Navigator.of(dialogContext).pop(),
            ),
            TuiButton(
              label: serverName == null ? "ADD" : "SAVE",
              icon: Icons.check,
              dense: true,
              active: true,
              onTap: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                final serverName = serverNameController.text.trim();
                final command = commandController.text.trim();
                final script = scriptController.text.trim();

                final payload = {
                  serverName: {'command': command, 'script': script},
                };

                fetchData('/mcp', 'PUT', data: {'server_def': payload});

                final index = mcpServers.indexWhere(
                  (e) => e.containsKey(serverName),
                );

                setState(() {
                  if (index == -1) {
                    mcpServers.add(payload);
                  } else {
                    mcpServers[index] = payload;
                  }
                });

                if (!context.mounted) return;

                Navigator.of(dialogContext).pop();
              },
            ),
          ],
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: serverNameController,
                  style: TextStyle(
                    color: Theme.of(dialogContext).colorScheme.onSurface,
                    fontSize: 13,
                  ),
                  decoration: tuiInputDecoration(
                    dialogContext,
                    labelText: 'Server name',
                    hintText: 'e.g. date',
                    prefixIcon: const Icon(Icons.dns, size: 18),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Enter a server name";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: commandController,
                  style: TextStyle(
                    color: Theme.of(dialogContext).colorScheme.onSurface,
                    fontSize: 13,
                  ),
                  decoration: tuiInputDecoration(
                    dialogContext,
                    labelText: 'Command',
                    hintText: 'e.g. /usr/bin/python3',
                    prefixIcon: const Icon(Icons.terminal, size: 18),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Enter a command";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: scriptController,
                  style: TextStyle(
                    color: Theme.of(dialogContext).colorScheme.onSurface,
                    fontSize: 13,
                  ),
                  decoration: tuiInputDecoration(
                    dialogContext,
                    labelText: 'Script path',
                    hintText: '/path/to/mcp_server.py',
                    prefixIcon: const Icon(Icons.insert_drive_file, size: 18),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Enter the script path";
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      serverNameController.dispose();
      commandController.dispose();
      scriptController.dispose();
    });
  }
}

class _FieldBlock extends StatelessWidget {
  final String label;
  final Widget child;

  const _FieldBlock({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TuiLabel(label, size: 9.5, color: TuiColors.muted(context)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _ThemeModeSelector extends StatelessWidget {
  final ThemeManager themeManager;
  final ValueChanged<ThemeMode> onChanged;

  const _ThemeModeSelector({
    required this.themeManager,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget button(ThemeMode mode, String label, IconData icon) {
      final active = themeManager.themeMode == mode;

      return TuiButton(
        label: label,
        icon: icon,
        dense: true,
        active: active,
        onTap: () => onChanged(mode),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        button(ThemeMode.system, 'SYSTEM', Icons.brightness_auto),
        button(ThemeMode.light, 'LIGHT', Icons.light_mode),
        button(ThemeMode.dark, 'DARK', Icons.dark_mode),
      ],
    );
  }
}

class _ModelSelectorRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onSelected;

  const _ModelSelectorRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: TuiColors.inputFill(context),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: _ModelSelectorContent(
        icon: icon,
        label: label,
        value: value,
        items: items,
        onSelected: onSelected,
      ),
    );
  }
}

class _LlmProviderSelector extends StatelessWidget {
  final String provider;
  final List<String> providers;
  final ValueChanged<String> onProviderSelected;
  final bool showServerUrl;
  final String serverUrl;
  final ValueChanged<String> onServerUrlChanged;

  const _LlmProviderSelector({
    required this.provider,
    required this.providers,
    required this.onProviderSelected,
    required this.showServerUrl,
    required this.serverUrl,
    required this.onServerUrlChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: TuiColors.inputFill(context),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModelSelectorContent(
            icon: Icons.dns_outlined,
            label: 'LLM PROVIDER',
            value: provider,
            items: providers,
            onSelected: onProviderSelected,
          ),
          if (showServerUrl) ...[
            Divider(height: 1, thickness: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.link,
                      size: 18,
                      color: TuiColors.muted(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TuiLabel(
                          'SERVER URL',
                          size: 9,
                          color: TuiColors.faint(context),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          initialValue: serverUrl,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          enableSuggestions: false,
                          style: TextStyle(color: cs.onSurface, fontSize: 13),
                          onChanged: onServerUrlChanged,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            if (!isValidHttpUrl(value ?? '')) {
                              return 'Enter a valid http(s) URL';
                            }
                            return null;
                          },
                          decoration: tuiInputDecoration(
                            context,
                            hintText: 'https://api.openai.com/v1',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModelSelectorContent extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onSelected;

  const _ModelSelectorContent({
    required this.icon,
    required this.label,
    required this.value,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = items.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: TuiColors.muted(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TuiLabel(label, size: 9, color: TuiColors.faint(context)),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          PopupMenuButton<String>(
            enabled: enabled,
            tooltip: enabled ? 'Select $label' : 'No options available',
            color: cs.surfaceContainerHighest,
            elevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
            onSelected: onSelected,
            itemBuilder: (context) => items
                .map(
                  (item) => PopupMenuItem<String>(
                    value: item,
                    height: 38,
                    child: Text(
                      item,
                      style: TextStyle(fontSize: 12, color: cs.onSurface),
                    ),
                  ),
                )
                .toList(growable: false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: enabled ? cs.outline : cs.outlineVariant,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TuiLabel(
                    enabled ? 'CHANGE' : 'EMPTY',
                    size: 9,
                    color: enabled ? cs.onSurface : TuiColors.faint(context),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.expand_more,
                    size: 16,
                    color: enabled ? cs.onSurface : TuiColors.faint(context),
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

class _ConfigSection extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final bool initiallyExpanded;

  const _ConfigSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
    this.initiallyExpanded = false,
  });

  @override
  State<_ConfigSection> createState() => _ConfigSectionState();
}

class _ConfigSectionState extends State<_ConfigSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: TuiColors.panel(context),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              hoverColor: TuiColors.softAccent(context, 0.08),
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: TuiColors.softAccent(context, 0.15),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: Icon(widget.icon, size: 16, color: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TuiLabel(
                            widget.title,
                            size: 11.5,
                            color: cs.onSurface,
                            weight: FontWeight.w700,
                          ),
                          const SizedBox(height: 3),
                          TuiLabel(
                            widget.subtitle,
                            size: 8.5,
                            color: TuiColors.faint(context),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.expand_more,
                        size: 20,
                        color: _expanded
                            ? cs.primary
                            : TuiColors.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 1, color: cs.outlineVariant),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: widget.children,
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
