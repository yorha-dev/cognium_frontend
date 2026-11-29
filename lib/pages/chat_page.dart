import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:file_picker/file_picker.dart';

import 'package:cognium_frontend/widgets/attachment_card.dart';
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
  final List<dynamic> modelsList = [];
  final List<AttachmentLocal> attachments = [];

  @override
  void initState() {
    super.initState();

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
      modelsList.clear();

      chatId = widget.chat?.id ?? 0;

      msgList.clear();

      setState(() {});

      if (chatId != 0) _getData();
    }
  }

  @override
  void dispose() {
    _socSub?.cancel();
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
          final data = jsonDecode(event);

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

          Message? message = msgList
              .where((m) => m.id == content['id'])
              .firstOrNull;

          if (message == null) {
            message = Message(
              id: id,
              role: role,
              content: '',
              attachments: null,
              metrics: null,
              timestamp: content['timestamp'],
            );

            msgList.add(message);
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

          if (!mounted) return;

          setState(() {
            if (_isNearBottom()) {
              _scrollToBottom();
            }
          });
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

    final msg = msgList.where((e) => e.id == msgId).single;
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

            if (msg.attachments == null && item['attachments'] != null) {
              _getFiles(item['id'], item['attachments']);
            }
          }
        }

        if (mounted) {
          setState(() {
            _scrollToBottom();
          });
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

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return true;

    final max = _scrollController.position.maxScrollExtent;
    final current = _scrollController.offset;

    return (max - current) < 200;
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

  @override
  Widget build(BuildContext context) {
    final chatCtrl = Provider.of<ChatController>(context, listen: true);
    final ttsPlayer = Provider.of<TTSPlayer>(context, listen: true);
    _recorder ??= Provider.of<STTRecorder>(context, listen: true);
    final isGenerating = widget.chat?.isGenerating ?? false;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            itemCount: msgList.length,
            itemBuilder: (_, index) {
              final data = msgList[index];

              return Align(
                alignment: data.role == 'user'
                    ? Alignment.centerRight
                    : Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 12,
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: data.role == 'user'
                        ? Theme.of(context).colorScheme.secondary
                        : Theme.of(context).colorScheme.surface,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (data.attachments != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final att in data.attachments!)
                              AttachmentCard(
                                file: att,
                                onRemove: null,
                                viewOnly: true,
                              ),
                          ],
                        ),

                      MarkdownBody(
                        data: data.content,
                        selectable: true,
                        styleSheet:
                            MarkdownStyleSheet.fromTheme(
                              Theme.of(context),
                            ).copyWith(
                              p: TextStyle(
                                color: data.role == 'user'
                                    ? Theme.of(context).colorScheme.onSecondary
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                        onTapLink: (text, href, title) {
                          null;
                        },
                      ),

                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (data.role != 'user' && data.metrics != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                "Generated ${data.metrics!['generated']} tokens • "
                                "${data.metrics!['time']} s • "
                                "${data.metrics!['tps']} t/s",
                                style: Theme.of(context).textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                            ),

                          if (data.role != 'user' &&
                              data.content != '' &&
                              !isGenerating)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child:
                                  (ttsPlayer.isPlaying &&
                                      ttsPlayer.id == data.id!)
                                  ? IconButton(
                                      icon: const Icon(Icons.stop),
                                      onPressed: () => ttsPlayer.stop(),
                                    )
                                  : IconButton(
                                      icon: const Icon(Icons.volume_up),
                                      onPressed: () async {
                                        final result = await fetchTTSData(
                                          chatId: chatId,
                                          msgId: data.id!,
                                        );

                                        if (result != null) {
                                          ttsPlayer.play(result, data.id!);
                                        }
                                      },
                                    ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            padding: const EdgeInsets.all(20),
            width: MediaQuery.of(context).size.width / 2,
            child: Column(
              children: [
                if (attachments.isNotEmpty)
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: attachments.length,
                      itemBuilder: (_, index) {
                        final file = attachments[index];

                        return AttachmentCard(
                          file: file,
                          onRemove: () {
                            fetchData(
                              '/uploads',
                              'DELETE',
                              data: {'file_name': attachments[index].name},
                            );

                            setState(() => attachments.removeAt(index));
                          },
                        );
                      },
                    ),
                  ),

                TextField(
                  controller: _textController,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.go,
                  enableInteractiveSelection: true,
                  onChanged: (_) {
                    setState(() => ());
                  },
                  minLines: 1,
                  maxLines: 10,
                  decoration: InputDecoration(labelText: "Type anything"),
                ),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    PopupMenuButton(
                      icon: const Icon(Icons.add),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          child: ListTile(
                            leading: const Icon(Icons.attach_file),
                            title: const Text('Attach File'),
                            onTap: () async {
                              final picContent = await pickFiles();
                              if (picContent.isNotEmpty) {
                                await uploadFile(picContent);

                                setState(() {
                                  attachments.addAll(picContent);
                                });
                              }
                            },
                          ),
                        ),

                        // Other buttons
                      ],
                    ),

                    const Spacer(),

                    isGenerating
                        ? IconButton(
                            icon: const CircularProgressIndicator(),
                            onPressed: null,
                            enableFeedback: false,
                          )
                        : (_textController.text.isEmpty
                              ? (_recorder!.isRecording
                                    ? IconButton(
                                        icon: Icon(Icons.stop),
                                        onPressed: () async {
                                          _recorder!.stop();

                                          if (_recorder!.data != null) {
                                            final decodedText =
                                                await uploadAudio(
                                                  _recorder!.data!,
                                                );

                                            if (decodedText is Map &&
                                                decodedText.containsKey(
                                                  'text',
                                                )) {
                                              setState(() {
                                                _textController.text =
                                                    decodedText['text'].trim();
                                              });
                                            }
                                          }
                                        },
                                      )
                                    : IconButton(
                                        icon: const Icon(Icons.mic),
                                        onPressed: () {
                                          _recorder!.record();
                                        },
                                      ))
                              : IconButton(
                                  icon: const Icon(Icons.send),
                                  onPressed: () {
                                    if (chatCtrl.selectedModel.isEmpty) return;

                                    final msg = Message(
                                      id: null,
                                      role: 'user',
                                      content: _textController.text.trim(),
                                      attachments: attachments.toList(
                                        growable: false,
                                      ),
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
                                  },
                                )),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
