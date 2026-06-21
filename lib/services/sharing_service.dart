// Receives text/URLs shared into the app from other apps' share sheets.
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

String? _extractText(List<SharedMediaFile> list) {
  for (final m in list) {
    if (m.type == SharedMediaType.text || m.type == SharedMediaType.url) {
      final t = m.path.trim();
      if (t.isNotEmpty) return t;
    }
  }
  return null;
}

/// Shared content that launched the app from cold (null if none).
Future<String?> getInitialSharedText() async =>
    _extractText(await ReceiveSharingIntent.instance.getInitialMedia());

/// Shared content while the app is already running.
Stream<String> sharedTextStream() => ReceiveSharingIntent.instance
    .getMediaStream()
    .map(_extractText)
    .where((t) => t != null)
    .cast<String>();

/// Clear the pending initial share so it isn't re-handled.
void resetSharing() => ReceiveSharingIntent.instance.reset();
