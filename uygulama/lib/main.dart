import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'audio/saz_audio.dart';
import 'config.dart';
import 'data/project_store.dart';
import 'spotify/spotify_auth.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(PerdeApp(store: ProjectStore(), auth: SpotifyAuth(), audio: SazAudio()));
}

class PerdeApp extends StatelessWidget {
  const PerdeApp({super.key, required this.store, required this.auth, required this.audio});
  final ProjectStore store;
  final SpotifyAuth auth;
  final SazAudio audio;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: sazTheme(),
      home: HomeScreen(store: store, auth: auth, audio: audio),
    );
  }
}
