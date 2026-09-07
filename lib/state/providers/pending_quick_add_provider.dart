/// Quick Add Widget trigger (Phase 3).
///
/// When the user taps the Baitna home-screen widget, the Android widget sends
/// an Intent with URI `io.baytna.app://add-tx`. `app_links` in `main.dart`
/// catches it and sets `pendingQuickAddProvider = true`.
///
/// `HomeScreen` listens on this provider (same pattern as `pendingShareProvider`)
/// and calls `_openAdd()` once the user is signed in and a workspace is selected.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `true` ⇢ the user just tapped the Quick Add widget and expects
/// the Add Transaction sheet to open on the next HomeScreen rebuild.
final pendingQuickAddProvider = StateProvider<bool>((ref) => false);
