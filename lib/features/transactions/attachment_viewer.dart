import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/tokens.dart';
import '../../data/remote/supabase_client.dart';

Future<void> showAttachmentViewer(
  BuildContext context,
  String attachment,
) async {
  final objectPath = _receiptsObjectPath(attachment);
  if (objectPath == null) {
    if (context.mounted) _showAttachmentError(context);
    return;
  }

  final signedUrl = await _createSignedUrl(objectPath);
  if (signedUrl == null) {
    if (context.mounted) _showAttachmentError(context);
    return;
  }

  final lowerPath = objectPath.toLowerCase();
  final isImage = lowerPath.endsWith('.jpg') ||
      lowerPath.endsWith('.jpeg') ||
      lowerPath.endsWith('.png') ||
      lowerPath.endsWith('.webp') ||
      lowerPath.endsWith('.heic');

  if (!isImage) {
    final opened = await launchUrl(
      Uri.parse(signedUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) _showAttachmentError(context);
    return;
  }

  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(12),
      child: Stack(
        children: [
          InteractiveViewer(
            minScale: 0.5,
            maxScale: 5,
            child: CachedNetworkImage(
              imageUrl: signedUrl,
              fit: BoxFit.contain,
              placeholder: (_, _) => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              errorWidget: (_, _, _) => Center(
                child: Text(
                  dialogContext.tr('attachment_load_failed'),
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: IconButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              icon: const Icon(Icons.close, color: Colors.white),
              tooltip: dialogContext.tr('close'),
            ),
          ),
        ],
      ),
    ),
  );
}

String? _receiptsObjectPath(String value) {
  final input = value.trim();
  if (input.isEmpty) return null;

  final uri = Uri.tryParse(input);
  if (uri != null && uri.hasScheme) {
    final segments = uri.pathSegments;
    final bucketIndex = segments.indexOf('receipts');
    if (bucketIndex < 0 || bucketIndex == segments.length - 1) return null;
    return segments
        .sublist(bucketIndex + 1)
        .map(Uri.decodeComponent)
        .join('/');
  }

  final normalized = input.replaceFirst(RegExp(r'^/+'), '');
  if (normalized.startsWith('receipts/')) {
    return normalized.substring('receipts/'.length);
  }
  return normalized;
}

Future<String?> _createSignedUrl(String objectPath) async {
  try {
    return await supabase.storage
        .from('receipts')
        .createSignedUrl(objectPath, 3600);
  } catch (_) {
    return null;
  }
}

void _showAttachmentError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(context.tr('attachment_open_failed'))),
  );
}

class AttachmentBadge extends StatelessWidget {
  final String attachment;
  final VoidCallback onTap;

  const AttachmentBadge({
    super.key,
    required this.attachment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final filePath = _receiptsObjectPath(attachment) ?? attachment;
    final lowerPath = filePath.toLowerCase();
    final isPdf = lowerPath.endsWith('.pdf');
    final isImage = lowerPath.endsWith('.jpg') ||
        lowerPath.endsWith('.jpeg') ||
        lowerPath.endsWith('.png') ||
        lowerPath.endsWith('.webp') ||
        lowerPath.endsWith('.heic');
    final fileName = Uri.decodeComponent(filePath.split('/').last);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 270),
          padding: const EdgeInsetsDirectional.only(start: 8, end: 4, top: 5, bottom: 5),
          decoration: BoxDecoration(
            color: AppTokens.glassFillOf(context, strong: true),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTokens.glassBorderOf(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPdf
                    ? Icons.picture_as_pdf_outlined
                    : isImage
                        ? Icons.image_outlined
                        : Icons.insert_drive_file_outlined,
                size: 16,
                color: AppTokens.inkOf(context),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTokens.caption.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.visibility_outlined,
                size: 18,
                color: AppTokens.inkOf(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
