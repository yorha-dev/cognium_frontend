import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:file_picker/file_picker.dart';

import 'package:cognium_frontend/widgets/attachment_card.dart';
import 'package:cognium_frontend/widgets/tui.dart';
import 'package:cognium_frontend/chat_controller.dart';
import 'package:cognium_frontend/services.dart';
import 'package:cognium_frontend/objects.dart';
import 'package:cognium_frontend/websocket/websocket.dart';
import 'package:cognium_frontend/media.dart';
import 'package:cognium_frontend/error/error_handler.dart';

class ChatPage extends StatefulWidget {
  final Chat? chat;

  const ChatPage({super.key, required this.chat});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final ErrorHandler errorHandler = ErrorHandler();
  late WebSocket _socket;
  StreamSubscription? _socSub;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textController = TextEditingController();
  STTRecorder? _recorder;
  late int chatId;
  final List<Message> msgList = [];
  final Map<int, Message> _messagesById = {};
  final List<AttachmentLocal> attachments = [];
  Timer? _rebuildTimer;
  bool _stickToBottom = true;

  static const Duration _streamRebuildInterval = Duration(milliseconds: 50);
  static const double _bottomThreshold = 200;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_handleScrollUpdate);

    _socket = WebSocket();

    chatId = widget.chat?.id ?? 0;

    if (chatId != 0) _getData();

    _addSub();
  }

  @override
  void didUpdateWidget(ChatPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.chat?.id != widget.chat?.id) {
      msgList.clear();
      _messagesById.clear();

      chatId = widget.chat?.id ?? 0;
      _stickToBottom = true;

      setState(() {});

      if (chatId != 0) _getData();
    }
  }

  @override
  void dispose() {
    _socSub?.cancel();
    _rebuildTimer?.cancel();
    _scrollController.dispose();
    _textController.dispose();
    _recorder?.dispose();
    _recorder = null;

    super.dispose();
  }

  void _addSub() {
    _socSub = _socket.events.listen(
      (event) {
        try {
          if (event is WebSocketDecodeError) {
            throw event.error;
          }

          final data = event;

          if (data is! Map<String, dynamic>) {
            return;
          }

          final content = data['content'];

          if (content is! Map<String, dynamic>) {
            return;
          }

          if (content['chat_id'] != chatId) return;

          final id = content['id'];
          final role = content['role'];
          final text = content['content'];

          if (id == null || role == null) return;

          final messageId = id as int;

          Message? message = _messagesById[messageId];

          if (message == null) {
            message = Message(
              id: messageId,
              role: role,
              content: '',
              attachments: null,
              metrics: null,
              timestamp: content['timestamp'],
            );

            msgList.add(message);
            _messagesById[messageId] = message;
          }

          if (message.attachments == null && content['attachments'] != null) {
            _getFiles(message.id!, content['attachments']);
          }

          if (text is String && text.isNotEmpty) {
            message.content += text;
          }

          if (content.containsKey('metrics')) {
            message.metrics = content['metrics'];
          }

          _scheduleRebuild();
        } catch (e) {
          errorHandler.register(
            AppError(
              category: ErrorCategory.internal,
              severity: ErrorSeverity.error,
              source: '_addSub',
              code: 'DATA_PROCESS_ERROR',
              detail: '$e',
              userMessage: "Something went wrong on Websocket communication.",
              stackTrace: StackTrace.current,
            ),
          );
        }
      },
      onDone: () => errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.warning,
          code: 'WEBSOCKET_STREAM_CLOSED',
          detail: 'Chat WebSocket stream has closed',
          userMessage: 'Chat WebSocket stream has closed.',
          source: '_addSub',
          stackTrace: StackTrace.current,
        ),
      ),
      onError: (err) => errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'WEBSOCKET_STREAM_ERROR',
          detail: '$err',
          userMessage: 'Chat WebSocket has ended with an error.',
          stackTrace: StackTrace.current,
        ),
      ),
    );
  }

  Future<void> _getFiles(int msgId, List fileNames) async {
    if (fileNames.isEmpty) return;

    final List<AttachmentRemote> files = [];
    for (final fileName in fileNames) {
      final file = await getFile(fileName['name']);

      files.add(file);
    }

    final msg = _messagesById[msgId];
    if (msg == null) return;

    setState(() {
      msg.attachments = files;
    });
  }

  Future<void> _getData() async {
    try {
      final resultMsg = await fetchData(
        '/chat/${widget.chat!.id}/message',
        'GET',
      );

      if (resultMsg is List) {
        for (final Map item in resultMsg) {
          if (item.containsKey('id') &&
              item.containsKey('role') &&
              item.containsKey('content') &&
              item.containsKey('attachments') &&
              item.containsKey('timestamp')) {
            final msg = Message(
              id: item['id'],
              role: item['role'],
              content: item['content'],
              attachments: null,
              metrics: null,
              timestamp: item['timestamp'],
            );

            msgList.add(msg);

            final msgId = msg.id;
            if (msgId != null) {
              _messagesById[msgId] = msg;
            }

            if (msg.attachments == null && item['attachments'] != null) {
              _getFiles(item['id'], item['attachments']);
            }
          }
        }

        if (mounted) {
          setState(() {});
          _scrollToBottom();
        }
      }
    } catch (err) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'UNKNOW_EVENT_ERROR',
          detail: '$err',
          userMessage: "An error has ocurred during chat retrieval.",
        ),
      );
    }
  }

  void _scheduleRebuild() {
    if (!mounted) return;

    if (_rebuildTimer?.isActive ?? false) return;

    _rebuildTimer = Timer(_streamRebuildInterval, () {
      if (!mounted) return;

      setState(() {});

      if (_stickToBottom) {
        _scrollToBottom();
      }
    });
  }

  void _handleScrollUpdate() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    _stickToBottom =
        (position.maxScrollExtent - position.pixels) < _bottomThreshold;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  Future<List<AttachmentLocal>> pickFiles() async {
    final List<AttachmentLocal> files = [];

    FilePickerResult? result = await FilePicker.pickFiles(
      allowMultiple: true,
      withData: true,
      withReadStream: true,
    );

    if (result != null) {
      for (final file in result.files) {
        List<int>? data;

        if (file.readStream != null) {
          data = [];
          await for (final d in file.readStream!) {
            data.addAll(d);
          }
        }

        files.add(
          AttachmentLocal(
            name: file.name,
            size: file.size,
            data: data != null ? Uint8List.fromList(data) : null,
          ),
        );
      }
    }

    return files;
  }

  Future<void> _attachFiles() async {
    final picContent = await pickFiles();
    if (picContent.isNotEmpty) {
      await uploadFile(picContent);

      if (!mounted) return;

      setState(() {
        attachments.addAll(picContent);
      });
    }
  }

  Future<void> _stopRecordingAndTranscribe() async {
    _recorder!.stop();

    if (_recorder!.data != null) {
      final decodedText = await uploadAudio(_recorder!.data!);

      if (decodedText is Map && decodedText.containsKey('text')) {
        if (!mounted) return;
        setState(() {
          _textController.text = decodedText['text'].trim();
        });
      }
    }
  }

  void _sendMessage(ChatController chatCtrl) {
    if (chatCtrl.selectedModel.isEmpty) return;

    final msg = Message(
      id: null,
      role: 'user',
      content: _textController.text.trim(),
      attachments: attachments.toList(growable: false),
      metrics: null,
      timestamp: null,
    );

    setState(() {
      msgList.add(msg);
    });

    final body = {
      'model': chatCtrl.selectedModel,
      'chat_id': chatId,
      'content': _textController.text.trim(),
      'attachments': attachments.map((e) {
        return {'name': e.name};
      }).toList(),
    };

    if (attachments.isNotEmpty) {
      setState(() {
        attachments.clear();
      });
    }

    _socket.send(chatId, body);

    _textController.clear();

    chatCtrl.generating(chatId);
  }

  MarkdownStyleSheet? _cachedMarkdownStyle;
  ColorScheme? _cachedMarkdownColorScheme;

  MarkdownStyleSheet _markdownStyle(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final cached = _cachedMarkdownStyle;
    if (cached != null && _cachedMarkdownColorScheme == cs) {
      return cached;
    }

    final base = MarkdownStyleSheet.fromTheme(theme);

    final style = base.copyWith(
      p: TextStyle(color: cs.onSurface, fontSize: 14, height: 1.5),
      code: TextStyle(
        color: cs.onSurface,
        backgroundColor: cs.surfaceContainerHighest,
        fontSize: 12.5,
        fontFamily: 'monospace',
      ),
      codeblockDecoration: BoxDecoration(
        color: cs.surface,
        border: Border.all(color: cs.outlineVariant),
      ),
      blockquoteDecoration: BoxDecoration(
        color: TuiColors.softAccent(context, 0.06),
        border: Border(left: BorderSide(color: cs.primary, width: 2)),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
    );

    _cachedMarkdownStyle = style;
    _cachedMarkdownColorScheme = cs;

    return style;
  }

  Widget _buildEmptyState(BuildContext context, bool isGenerating) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: TuiPanel(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 10, height: 10, color: cs.primary),
                    const SizedBox(width: 10),
                    TuiLabel(
                      isGenerating
                          ? 'PROCESSING REQUEST'
                          : 'AWAITING TRANSMISSION',
                      size: 12,
                      color: cs.onSurface,
                      weight: FontWeight.w700,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(height: 1, color: cs.outlineVariant),
                const SizedBox(height: 14),
                Text(
                  isGenerating
                      ? 'The local engine is preparing a response...'
                      : 'Start a new conversation below. Attach files, dictate with your voice, or type a message to begin.',
                  style: TextStyle(
                    color: TuiColors.muted(context),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _FeatureTag(icon: Icons.attach_file, label: 'ATTACHMENTS'),
                    _FeatureTag(icon: Icons.mic_none, label: 'VOICE INPUT'),
                    _FeatureTag(icon: Icons.volume_up, label: 'TEXT TO SPEECH'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetrics(BuildContext context, Message data) {
    final metrics = data.metrics;
    if (metrics == null) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        _MetricChip(label: 'TOKENS', value: '${metrics['generated']}'),
        _MetricChip(label: 'TIME', value: '${metrics['time']} s'),
        _MetricChip(label: 'SPEED', value: '${metrics['tps']} t/s'),
      ],
    );
  }

  Widget _buildTtsControl(
    BuildContext context,
    Message data,
    TTSPlayer ttsPlayer,
  ) {
    final playing = ttsPlayer.isPlaying && ttsPlayer.id == data.id;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TuiLabel(
          playing ? 'TTS // PLAYING' : 'TTS',
          size: 9,
          color: TuiColors.muted(context),
        ),
        const SizedBox(width: 6),
        TuiIconButton(
          icon: playing ? Icons.stop : Icons.volume_up,
          tooltip: playing ? 'Stop audio playback' : 'Play message audio',
          dense: true,
          size: 32,
          active: playing,
          onTap: () async {
            if (playing) {
              ttsPlayer.stop();
              return;
            }

            final result = await fetchTTSData(chatId: chatId, msgId: data.id!);

            if (result != null) {
              ttsPlayer.play(result, data.id!);
            }
          },
        ),
      ],
    );
  }

  Widget _buildMessage(
    BuildContext context,
    Message data,
    TTSPlayer ttsPlayer,
    bool isGenerating,
    bool compact,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isUser = data.role == 'user';
    final content = '${data.content ?? ''}';
    final hasAttachments =
        data.attachments != null && data.attachments!.isNotEmpty;
    final showFooter =
        !isUser &&
        (data.metrics != null ||
            (data.id != null && content != '' && !isGenerating));

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: compact ? double.infinity : (isUser ? 720 : 860),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: isUser
                ? Color.lerp(cs.surfaceContainer, cs.primary, 0.08)
                : cs.surfaceContainer,
            border: Border.all(color: isUser ? cs.outline : cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isUser
                      ? Color.lerp(cs.surfaceContainer, cs.primary, 0.14)
                      : Color.lerp(cs.surfaceContainer, cs.secondary, 0.08),
                  border: Border(bottom: BorderSide(color: cs.outlineVariant)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      color: isUser ? cs.primary : cs.tertiary,
                    ),
                    const SizedBox(width: 8),
                    TuiLabel(
                      isUser ? 'OPERATOR // YOU' : 'COGNIUM // ASSISTANT',
                      size: 9.5,
                      color: cs.onSurface,
                      weight: FontWeight.w600,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(compact ? 12 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasAttachments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final att in data.attachments!)
                              AttachmentCard(
                                file: att,
                                onRemove: null,
                                viewOnly: true,
                              ),
                          ],
                        ),
                      ),
                    MarkdownBody(
                      data: content,
                      selectable: true,
                      styleSheet: _markdownStyle(context),
                      onTapLink: (text, href, title) {},
                    ),
                    if (showFooter)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            if (data.metrics != null)
                              _buildMetrics(context, data),
                            if (data.id != null &&
                                content != '' &&
                                !isGenerating)
                              _buildTtsControl(context, data, ttsPlayer),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageList(
    BuildContext context,
    TTSPlayer ttsPlayer,
    bool isGenerating,
    bool compact,
  ) {
    final horizontal = compact ? 12.0 : 24.0;

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 24),
      itemCount: msgList.length,
      itemBuilder: (context, index) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: _buildMessage(
              context,
              msgList[index],
              ttsPlayer,
              isGenerating,
              compact,
            ),
          ),
        );
      },
    );
  }

  Widget _buildComposer(
    BuildContext context,
    ChatController chatCtrl,
    bool isGenerating,
    bool compact,
  ) {
    final cs = Theme.of(context).colorScheme;
    final horizontal = compact ? 12.0 : 24.0;

    return Container(
      decoration: BoxDecoration(
        color: Color.lerp(cs.surface, cs.surfaceContainer, 0.35),
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      padding: EdgeInsets.fromLTRB(
        horizontal,
        10,
        horizontal,
        compact ? 10 : 14,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (attachments.isNotEmpty) ...[
                SizedBox(
                  height: 70,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: attachments.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final file = attachments[index];

                      return AttachmentCard(
                        file: file,
                        onRemove: () {
                          fetchData(
                            '/uploads',
                            'DELETE',
                            data: {'file_name': file.name},
                          );

                          setState(() => attachments.remove(file));
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Container(
                decoration: BoxDecoration(
                  color: cs.surfaceContainer,
                  border: Border.all(color: cs.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: cs.outlineVariant),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.memory,
                            size: 14,
                            color: TuiColors.muted(context),
                          ),
                          const SizedBox(width: 7),
                          TuiLabel(
                            'LLM MODEL',
                            size: 8.5,
                            color: TuiColors.faint(context),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: PopupMenuButton<String>(
                                enabled:
                                    chatCtrl.llmModels.isNotEmpty &&
                                    !isGenerating,
                                tooltip: chatCtrl.llmModels.isEmpty
                                    ? 'No LLM models available'
                                    : 'Select LLM model',
                                color: cs.surfaceContainerHighest,
                                elevation: 0,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero,
                                ),
                                onSelected: chatCtrl.setSelectedModel,
                                itemBuilder: (context) => chatCtrl.llmModels
                                    .map(
                                      (model) => PopupMenuItem<String>(
                                        value: model,
                                        height: 38,
                                        child: Text(
                                          model,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.onSurface,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(growable: false),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: cs.outlineVariant,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          chatCtrl.selectedModel.isNotEmpty
                                              ? chatCtrl.selectedModel
                                              : (chatCtrl.loadingModels
                                                    ? 'LOADING...'
                                                    : 'NONE'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: cs.onSurface,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.expand_more,
                                        size: 15,
                                        color: TuiColors.muted(context),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (chatCtrl.loadingModels)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.4,
                                  color: cs.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(4),
                          child: PopupMenuButton<int>(
                            tooltip: 'Attach files',
                            color: cs.surfaceContainerHighest,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                            icon: Icon(
                              Icons.add,
                              color: TuiColors.muted(context),
                              size: 20,
                            ),
                            itemBuilder: (context) => [
                              PopupMenuItem<int>(
                                value: 0,
                                height: 42,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.attach_file,
                                      size: 16,
                                      color: cs.onSurface,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Attach file',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            onSelected: (_) {
                              _attachFiles();
                            },
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _textController,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (value) {
                              if (!isGenerating && value.trim().isNotEmpty) {
                                _sendMessage(chatCtrl);
                              }
                            },
                            enableInteractiveSelection: true,
                            minLines: 1,
                            maxLines: 8,
                            style: TextStyle(
                              fontSize: 14,
                              color: cs.onSurface,
                              height: 1.4,
                            ),
                            cursorColor: cs.primary,
                            decoration: InputDecoration(
                              hintText: 'Transmit a message...',
                              hintStyle: TextStyle(
                                color: TuiColors.faint(context),
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(4),
                          child: ValueListenableBuilder(
                            valueListenable: _textController,
                            builder: (context, value, _) {
                              if (isGenerating) {
                                return Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: TuiColors.panel(context),
                                    border: Border.all(
                                      color: cs.outlineVariant,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(11),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.6,
                                      color: cs.primary,
                                    ),
                                  ),
                                );
                              }

                              if (value.text.isEmpty) {
                                if (_recorder!.isRecording) {
                                  return TuiIconButton(
                                    icon: Icons.stop,
                                    tooltip: 'Stop recording',
                                    active: true,
                                    onTap: () => _stopRecordingAndTranscribe(),
                                  );
                                }

                                return TuiIconButton(
                                  icon: Icons.mic_none,
                                  tooltip: 'Record voice',
                                  onTap: () {
                                    _recorder!.record();
                                  },
                                );
                              }

                              return TuiIconButton(
                                icon: Icons.send,
                                tooltip: 'Send message',
                                active: true,
                                onTap: () => _sendMessage(chatCtrl),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TuiLabel(
                      compact
                          ? 'ENTER TO SEND'
                          : 'ENTER TO SEND // LOCAL SESSION',
                      size: 8.5,
                      color: TuiColors.faint(context),
                    ),
                  ),
                  if (isGenerating)
                    TuiLabel(
                      'GENERATING RESPONSE...',
                      size: 8.5,
                      color: cs.primary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatCtrl = Provider.of<ChatController>(context, listen: true);
    final ttsPlayer = Provider.of<TTSPlayer>(context, listen: true);
    _recorder ??= Provider.of<STTRecorder>(context, listen: true);
    final isGenerating = widget.chat?.isGenerating ?? false;
    final compact = MediaQuery.sizeOf(context).width < 760;

    return Column(
      children: [
        Expanded(
          child: msgList.isEmpty
              ? _buildEmptyState(context, isGenerating)
              : _buildMessageList(context, ttsPlayer, isGenerating, compact),
        ),
        _buildComposer(context, chatCtrl, isGenerating, compact),
      ],
    );
  }
}

class _FeatureTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = TuiColors.scheme(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: TuiColors.inputFill(context),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.primary),
          const SizedBox(width: 6),
          TuiLabel(label, size: 8.5, color: TuiColors.muted(context)),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;

  const _MetricChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = TuiColors.scheme(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: TuiColors.inputFill(context),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TuiLabel(label, size: 8, color: TuiColors.faint(context)),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              color: cs.onSurface,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
