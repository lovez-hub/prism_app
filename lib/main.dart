import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/local/preferences_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Persisted state is read once, before the first frame, so no screen has to
  // render a "loading your settings" state.
  final store = await PreferencesStore.open();
  runApp(PrismApp(store: store));
}
