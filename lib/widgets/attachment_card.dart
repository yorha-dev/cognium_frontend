import 'package:flutter/material.dart';

import 'package:cognium_frontend/objects.dart';
import 'package:cognium_frontend/widgets/tui.dart';

class AttachmentCard extends StatelessWidget {
  final AttachmentBase file;
  final VoidCallback? onRemove;
  final bool viewOnly;

  const AttachmentCard({
    super.key,
    required this.file,
    required this.onRemove,
    this.viewOnly = false,
  });

  String get _extension {
    final name = file.name;
    final index = name.lastIndexOf('.');
    if (index < 0 || index == name.length - 1) return '';
    return name.substring(index + 1).toLowerCase();
  }

  bool _isPreviewableImage(String extension) {
    return const {'png', 'jpg', 'jpeg', 'webp', 'gif'}.contains(extension);
  }

  IconData _iconForExtension(String extension) {
    switch (extension) {
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'webp':
      case 'svg':
      case 'gif':
        return Icons.image;
      case 'mp4':
      case 'mkv':
        return Icons.video_file;
      case 'mp3':
      case 'wav':
        return Icons.audio_file;
      default:
        return Icons.text_snippet;
    }
  }

  String _formatSize(int size) => '${(size / 1024).toStringAsFixed(1)} KB';

  Future<void> _showImageDialog(BuildContext context) {
    final data = file.data;
    if (data == null) return Future.value();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final cs = Theme.of(dialogContext).colorScheme;
        final size = MediaQuery.sizeOf(dialogContext);

        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(16),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 920,
              maxHeight: size.height * 0.88,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: TuiColors.panel(dialogContext),
                border: Border.all(color: cs.outline),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                    decoration: BoxDecoration(
                      color: TuiColors.softAccent(dialogContext, 0.08),
                      border: Border(
                        bottom: BorderSide(color: cs.outlineVariant),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.image, size: 15, color: cs.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            file.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: cs.onSurface,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TuiIconButton(
                          icon: Icons.close,
                          tooltip: 'Close image preview',
                          dense: true,
                          size: 32,
                          onTap: () => Navigator.of(dialogContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: InteractiveViewer(
                        minScale: 0.5,
                        maxScale: 4,
                        child: Image.memory(
                          data,
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImagePreview(BuildContext context) {
    final cs = TuiColors.scheme(context);
    final data = file.data!;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Material(
        color: TuiColors.panel(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: cs.outlineVariant),
        ),
        child: InkWell(
          onTap: () => _showImageDialog(context),
          hoverColor: TuiColors.softAccent(context, 0.1),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 168,
                color: cs.surface,
                child: Image.memory(
                  data,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: cs.outlineVariant)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.image,
                      size: 13,
                      color: TuiColors.muted(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: cs.onSurface, fontSize: 10.5),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TuiLabel(
                      _formatSize(file.size),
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
    );
  }

  Widget _buildFileTile(BuildContext context, String extension) {
    final cs = TuiColors.scheme(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 290),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: TuiColors.panel(context),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: TuiColors.softAccent(context, 0.08),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Icon(
                _iconForExtension(extension),
                size: 20,
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  TuiLabel(
                    _formatSize(file.size),
                    size: 9,
                    color: TuiColors.faint(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditable(
    BuildContext context,
    String extension,
    bool previewable,
    bool hasImage,
  ) {
    final cs = TuiColors.scheme(context);

    return Container(
      width: 234,
      height: 62,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: TuiColors.panel(context),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: TuiColors.softAccent(context, 0.08),
            ),
            foregroundDecoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
            ),
            child: previewable && hasImage
                ? Image.memory(
                    file.data!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  )
                : Icon(
                    _iconForExtension(extension),
                    size: 19,
                    color: cs.primary,
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                TuiLabel(
                  _formatSize(file.size),
                  size: 8.5,
                  color: TuiColors.faint(context),
                ),
              ],
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 4),
            TuiIconButton(
              icon: Icons.close,
              tooltip: 'Remove ${file.name}',
              dense: true,
              size: 28,
              onTap: onRemove,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final extension = _extension;
    final previewable = _isPreviewableImage(extension);
    final hasImage = previewable && file.data != null && file.data!.isNotEmpty;

    if (!viewOnly) {
      return _buildEditable(context, extension, previewable, hasImage);
    }

    if (previewable && hasImage) {
      return _buildImagePreview(context);
    }

    return _buildFileTile(context, extension);
  }
}
