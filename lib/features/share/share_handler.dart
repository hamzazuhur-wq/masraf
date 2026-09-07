/// مشاركة أندرويد — يستقبل ملفات (صور/PDF) من نظام Share sheet
/// ويربطها بـ `pendingShareProvider` ليفتح AddTransactionSheet مسبق التعبئة.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_handler/share_handler.dart';

class PendingShare {
  final String path;
  final SharedAttachmentType? type;
  const PendingShare({required this.path, this.type});
}

final pendingShareProvider = StateProvider<PendingShare?>((ref) => null);

StreamSubscription<SharedMedia>? _sub;

Future<void> initShareListener(WidgetRef ref) async {
  // 1) cold start: shared file delivered before Flutter started
  try {
    final initial = await ShareHandlerPlatform.instance.getInitialSharedMedia();
    if (initial != null) {
      _publish(ref, initial);
    }
  } catch (_) {}

  // 2) warm: shared while app is already in memory
  _sub?.cancel();
  _sub = ShareHandlerPlatform.instance.sharedMediaStream.listen((media) {
    if (media.attachments != null) _publish(ref, media);
  });
}

void _publish(WidgetRef ref, SharedMedia media) {
  final attachments = media.attachments;
  if (attachments == null || attachments.isEmpty) return;
  final first = attachments.first;
  if (first == null) return;
  final path = first.path;
  if (path.isEmpty) return;
  ref.read(pendingShareProvider.notifier).state =
      PendingShare(path: path, type: first.type);
}

void disposeShareListener() {
  _sub?.cancel();
  _sub = null;
}
