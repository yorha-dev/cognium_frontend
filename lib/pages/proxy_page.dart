import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import 'package:cognium_frontend/pages/config_page.dart';
import 'package:cognium_frontend/services.dart';
import 'package:cognium_frontend/pages/chat_page.dart';
import 'package:cognium_frontend/chat_controller.dart';
import 'package:cognium_frontend/error/error_handler.dart';
import 'package:cognium_frontend/objects.dart';
import 'package:cognium_frontend/widgets/tui.dart';

enum Pages { chatPage, imagePage, configPage }

class ProxyPage extends StatefulWidget {
  const ProxyPage({super.key});

  @override
  State<ProxyPage> createState() => _ProxyPageState();
}

class _ProxyPageState extends State<ProxyPage> {
  final ErrorHandler errorHandler = ErrorHandler();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Pages pageType = Pages.chatPage;

  Future<void> deleteChat(int chatId) async {
    try {
      fetchData('/chat/$chatId', 'DELETE');
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while deleting chat.",
          source: 'deleteChat',
        ),
      );
    }
  }

  Future<void> renameChat(int chatId, String title) async {
    try {
      fetchData('/chat/$chatId', 'PATCH', data: {'title': title});
    } catch (e) {
      errorHandler.register(
        AppError(
          category: ErrorCategory.network,
          severity: ErrorSeverity.error,
          code: 'DATA_FETCH_ERROR',
          detail: '$e',
          userMessage: "An error has ocurred while renaming chat.",
          source: 'renameChat',
        ),
      );
    }
  }

  Chat? _currentChat(ChatController controller) {
    final id = controller.chatIndex;
    final chats = controller.chatList;
    return chats.where((c) => c.id == id).firstOrNull;
  }

  void _selectPage(Pages page) {
    setState(() {
      pageType = page;
    });

    _scaffoldKey.currentState?.closeDrawer();
  }

  void _openChat(ChatController controller, Chat? item) {
    setState(() {
      pageType = Pages.chatPage;
    });

    controller.modifyIndex(item?.id ?? 0);
    _scaffoldKey.currentState?.closeDrawer();
  }

  Future<void> _showRenameDialog(Chat item) async {
    final newTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return _RenameChatDialog(initialTitle: item.title ?? '');
      },
    );

    if (!mounted || newTitle == null) return;

    final title = newTitle.trim();
    if (title.isEmpty) return;

    renameChat(item.id!, title);

    setState(() {
      item.title = title;
    });
  }

  Future<void> _confirmDeleteChat(ChatController controller, Chat item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final cs = Theme.of(dialogContext).colorScheme;
        final chatTitle = (item.title == null || item.title!.trim().isEmpty)
            ? 'Chat #${item.id}'
            : item.title!;

        return TuiDialog(
          title: 'DELETE TRANSMISSION',
          subtitle: 'CHAT // PERMANENT ACTION',
          maxWidth: 430,
          actions: [
            TuiButton(
              label: 'CANCEL',
              dense: true,
              onTap: () => Navigator.of(dialogContext).pop(false),
            ),
            TuiButton(
              label: 'DELETE',
              icon: Icons.delete_outline,
              dense: true,
              active: true,
              onTap: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
          child: Text(
            'Remove "$chatTitle" and its local messages?',
            style: TextStyle(color: cs.onSurface, fontSize: 13, height: 1.5),
          ),
        );
      },
    );

    if (!mounted || confirmed != true) return;

    deleteChat(item.id!);

    final wasActive = item.id! == controller.chatIndex;

    setState(() {
      controller.chatList.remove(item);
    });

    if (wasActive) {
      controller.modifyIndex(0);
    }
  }

  String _pageCode(Pages page) {
    return switch (page) {
      Pages.chatPage => 'TRANSMISSION',
      Pages.imagePage => 'IMAGE',
      Pages.configPage => 'CONFIG',
    };
  }

  Widget _buildTopBar(
    BuildContext context,
    ChatController controller, {
    required bool showMenu,
  }) {
    final cs = Theme.of(context).colorScheme;
    final chat = _currentChat(controller);

    final title = switch (pageType) {
      Pages.chatPage =>
        chat == null
            ? 'NEW TRANSMISSION'
            : ((chat.title == null || chat.title!.trim().isEmpty)
                  ? 'CHAT #${chat.id}'
                  : chat.title!.toUpperCase()),
      Pages.imagePage => 'IMAGE MODULE',
      Pages.configPage => 'SYSTEM CONFIGURATION',
    };

    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        border: Border(bottom: BorderSide(color: cs.outline)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          if (showMenu)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TuiIconButton(
                icon: Icons.menu,
                tooltip: 'Open navigation',
                onTap: () => _scaffoldKey.currentState?.openDrawer(),
              ),
            ),
          Container(width: 3, height: 22, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TuiLabel(
                  'COGNIUM // ${_pageCode(pageType)}',
                  size: 8.5,
                  color: TuiColors.faint(context),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          if (!showMenu)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 6, height: 6, color: cs.tertiary),
                  const SizedBox(width: 8),
                  TuiLabel(
                    'LOCAL SESSION',
                    size: 9,
                    color: TuiColors.muted(context),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Material(
        color: active
            ? Color.lerp(cs.surfaceContainer, cs.primary, 0.14)!
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: active ? cs.outline : Colors.transparent),
        ),
        child: InkWell(
          onTap: onTap,
          hoverColor: TuiColors.softAccent(context, 0.12),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
                  color: active ? cs.primary : Colors.transparent,
                ),
                const SizedBox(width: 10),
                Icon(
                  icon,
                  size: 17,
                  color: active ? cs.primary : TuiColors.muted(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TuiLabel(
                    label,
                    size: 10,
                    color: active ? cs.onSurface : TuiColors.muted(context),
                    weight: active ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                if (active) Container(width: 5, height: 5, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConversationItem(
    BuildContext context,
    ChatController controller,
    Chat item,
    bool active,
  ) {
    final cs = Theme.of(context).colorScheme;
    final rawTitle = item.title?.trim() ?? '';
    final title = rawTitle.isEmpty ? 'CHAT #${item.id}' : rawTitle;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active
            ? Color.lerp(cs.surfaceContainer, cs.primary, 0.14)!
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: active ? cs.outline : Colors.transparent),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 44,
              color: active ? cs.primary : Colors.transparent,
            ),
            Expanded(
              child: InkWell(
                onTap: () => _openChat(controller, item),
                hoverColor: TuiColors.softAccent(context, 0.1),
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                  child: Row(
                    children: [
                      if (item.isGenerating)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: cs.primary,
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.subdirectory_arrow_right,
                            size: 14,
                            color: active
                                ? cs.primary
                                : TuiColors.faint(context),
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: active
                                    ? cs.onSurface
                                    : TuiColors.muted(context),
                                fontSize: 12,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            TuiLabel(
                              'ID ${item.id}',
                              size: 8,
                              color: TuiColors.faint(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PopupMenuButton<int>(
              tooltip: 'Chat actions',
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.more_vert,
                size: 16,
                color: TuiColors.faint(context),
              ),
              color: cs.surfaceContainerHighest,
              elevation: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              itemBuilder: (context) => [
                PopupMenuItem<int>(
                  value: 0,
                  height: 40,
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 15, color: cs.onSurface),
                      const SizedBox(width: 10),
                      Text(
                        'Rename',
                        style: TextStyle(fontSize: 12, color: cs.onSurface),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem<int>(
                  value: 1,
                  height: 40,
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 15, color: cs.error),
                      const SizedBox(width: 10),
                      Text(
                        'Delete',
                        style: TextStyle(fontSize: 12, color: cs.error),
                      ),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 0) {
                  _showRenameDialog(item);
                } else {
                  _confirmDeleteChat(controller, item);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar(BuildContext context, ChatController controller) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: cs.surfaceContainer,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      border: Border.all(color: cs.primary),
                    ),
                    child: Center(
                      child: Text(
                        'C',
                        style: TextStyle(
                          color: cs.onPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'COGNIUM',
                          style: TextStyle(
                            color: cs.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        TuiLabel(
                          'AUTOMATA INTERFACE // v0.1.0',
                          size: 8.5,
                          color: TuiColors.muted(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: TuiButton(
                label: 'NEW TRANSMISSION',
                icon: Icons.add,
                active: true,
                expand: true,
                onTap: () => _openChat(controller, null),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: TuiLabel(
                'MODULES',
                size: 9,
                color: TuiColors.faint(context),
              ),
            ),
            _buildNavItem(
              context,
              icon: Icons.chat_bubble_outline,
              label: 'CHAT',
              active: pageType == Pages.chatPage,
              onTap: () => _selectPage(Pages.chatPage),
            ),
            _buildNavItem(
              context,
              icon: Icons.image_outlined,
              label: 'IMAGE',
              active: pageType == Pages.imagePage,
              onTap: () => _selectPage(Pages.imagePage),
            ),
            _buildNavItem(
              context,
              icon: Icons.tune,
              label: 'CONFIG',
              active: pageType == Pages.configPage,
              onTap: () => _selectPage(Pages.configPage),
            ),
            const SizedBox(height: 8),
            Container(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TuiLabel(
                    'TRANSMISSIONS',
                    size: 9,
                    color: TuiColors.faint(context),
                  ),
                  TuiLabel(
                    controller.chatList.length.toString().padLeft(2, '0'),
                    size: 9,
                    color: TuiColors.muted(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: controller.chatList.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: TuiLabel(
                          'NO TRANSMISSIONS YET',
                          size: 9,
                          color: TuiColors.faint(context),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      itemCount: controller.chatList.length,
                      itemBuilder: (context, index) {
                        final item = controller.chatList[index];

                        return _buildConversationItem(
                          context,
                          controller,
                          item,
                          item.id == controller.chatIndex,
                        );
                      },
                    ),
            ),
            Container(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  Container(width: 6, height: 6, color: cs.tertiary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TuiLabel(
                      'LOCAL RUNTIME // PRIVATE BY DEFAULT',
                      size: 8.5,
                      color: TuiColors.faint(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(ChatController controller) {
    return switch (pageType) {
      Pages.chatPage => ChatPage(chat: _currentChat(controller)),
      Pages.imagePage => const _ImageModulePlaceholder(),
      Pages.configPage => const ConfigPage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<ChatController>(context, listen: true);
    final cs = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        final sidebar = _buildSidebar(context, controller);
        final narrowDrawerWidth = constraints.maxWidth * 0.86;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: cs.surface,
          drawer: wide
              ? null
              : Drawer(
                  width: narrowDrawerWidth < 304 ? narrowDrawerWidth : 304,
                  backgroundColor: cs.surfaceContainer,
                  elevation: 0,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                  child: sidebar,
                ),
          body: Row(
            children: [
              if (wide) SizedBox(width: 304, child: sidebar),
              if (wide) Container(width: 1, color: cs.outline),
              Expanded(
                child: Column(
                  children: [
                    _buildTopBar(context, controller, showMenu: !wide),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(pageType),
                          child: _buildPage(controller),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ImageModulePlaceholder extends StatelessWidget {
  const _ImageModulePlaceholder();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: TuiPanel(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 8, height: 8, color: cs.tertiary),
                    const SizedBox(width: 10),
                    TuiLabel(
                      'MODULE // IMAGE',
                      size: 11,
                      color: cs.onSurface,
                      weight: FontWeight.w700,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(height: 1, color: cs.outlineVariant),
                const SizedBox(height: 14),
                Text(
                  'Image generation is not available in this build.',
                  style: TextStyle(
                    color: TuiColors.muted(context),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: TuiLabel(
                    'STATUS // FUTURE FEATURE',
                    size: 9,
                    color: cs.tertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RenameChatDialog extends StatefulWidget {
  final String initialTitle;

  const _RenameChatDialog({required this.initialTitle});

  @override
  State<_RenameChatDialog> createState() => _RenameChatDialogState();
}

class _RenameChatDialogState extends State<_RenameChatDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    Navigator.of(context).pop(title);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return TuiDialog(
      title: 'RENAME TRANSMISSION',
      subtitle: 'CHAT // UPDATE TITLE',
      maxWidth: 440,
      actions: [
        TuiButton(
          label: 'CANCEL',
          dense: true,
          onTap: () => Navigator.of(context).pop(),
        ),
        TuiButton(
          label: 'SAVE',
          icon: Icons.check,
          dense: true,
          active: true,
          onTap: _submit,
        ),
      ],
      child: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        style: TextStyle(color: cs.onSurface, fontSize: 13),
        decoration: tuiInputDecoration(
          context,
          labelText: 'Chat title',
          hintText: 'Enter a title',
        ),
      ),
    );
  }
}
