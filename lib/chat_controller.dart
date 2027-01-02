import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:cognium_frontend/objects.dart';
import 'package:cognium_frontend/services.dart';
import 'package:cognium_frontend/error/error_handler.dart';

class ChatController extends ChangeNotifier {
  final ErrorHandler errorHandler = ErrorHandler();
  final List<Chat> _chatList = [];
  final List<String> _llmModels = [];
  int _chatIndex = 0;
  int _modelsRequestId = 0;
  bool _loadingModels = false;
  String _llmProvider = '';
  String _selectedModel = '';

  ChatController() {
    updateChatList();
    loadLlmModels();
  }

  List<Chat> get chatList => _chatList;
  int get chatIndex => _chatIndex;
  List<String> get llmModels => List.unmodifiable(_llmModels);
  bool get loadingModels => _loadingModels;
  String get llmProvider => _llmProvider;
  String get selectedModel => _selectedModel;

  void setSelectedModel(String model) {
    if (_selectedModel == model) return;

    _selectedModel = model;

    notifyListeners();
  }

  void generating(int chatId) {
    final result = _chatList.where((chat) => chat.id == chatId);
    if (result.isNotEmpty) {
      result.first.isGenerating = true;
      notifyListeners();
    }
  }

  void stopGenerating(int chatId) {
    final result = _chatList.where((chat) => chat.id == chatId);
    if (result.isNotEmpty) {
      result.first.isGenerating = false;
      notifyListeners();
    }
  }

  Future<void> loadLlmModels() async {
    final requestId = ++_modelsRequestId;
    _loadingModels = true;
    notifyListeners();

    try {
      final result = await fetchData('/models/Text?selected=1', 'GET');

      if (requestId != _modelsRequestId) return;

      if (result is Map && result['models'] is List) {
        final models = (result['models'] as List)
            .map((model) => model.toString())
            .where((model) => model.isNotEmpty)
            .toList();

        final provider = result['provider'];
        if (provider is String) _llmProvider = provider;

        final selected = result['selected_model'];
        if (selected is String && selected.trim().isNotEmpty) {
          final selectedModel = selected.trim();
          if (!models.contains(selectedModel)) {
            models.insert(0, selectedModel);
          }

          _selectedModel = selectedModel;
        } else if (_selectedModel.isEmpty || !models.contains(_selectedModel)) {
          _selectedModel = models.isNotEmpty ? models.first : '';
        }

        _llmModels
          ..clear()
          ..addAll(models);

        notifyListeners();
      }
    } catch (e) {
      if (requestId != _modelsRequestId) return;

      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while retrieving LLM models.",
          source: 'loadLlmModels',
        ),
      );
    } finally {
      if (requestId == _modelsRequestId) {
        _loadingModels = false;
        notifyListeners();
      }
    }
  }

  Future<void> updateChatList() async {
    try {
      final result = await fetchData('/chat', 'GET');

      if (result is List && _chatList.length < result.length) {
        final slice = _chatList.isEmpty
            ? result
            : result.sublist(_chatList.length);

        for (final item in slice) {
          if (item.containsKey('id') &&
              item.containsKey('title') &&
              item.containsKey('timestamp')) {
            _chatList.add(
              Chat(
                id: item['id'],
                title: item['title'],
                timestamp: item['timestamp'],
                isGenerating: false,
              ),
            );
          }
        }
      }
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while retrieving chat list.",
          source: 'updateChatList',
        ),
      );
    }

    notifyListeners();
  }

  void modifyIndex(int index) {
    if (_chatIndex == index) return;

    _chatIndex = index;

    notifyListeners();
  }
}
