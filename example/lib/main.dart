import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:metered/metered.dart';

void main() => runApp(const PodcastApp());

const _green = Color(0xFF0B6B4F);
const _amber = Color(0xFFB45309);

class PodcastApp extends StatelessWidget {
  const PodcastApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Metered',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _green,
        primary: _green,
        surface: Colors.white,
      ),
    ),
    home: const PodcastPage(),
  );
}

/// An episode that downloads when that is free. The download itself is pretend.
class Episode extends ChangeNotifier {
  Episode(this.title, this.megabytes);

  final String title;
  final int megabytes;
  double progress = 0;
  bool anyway = false;
  bool get isDone => progress >= 1;

  void downloadAnyway() {
    anyway = true;
    notifyListeners();
  }

  void step() {
    progress = (progress + 2 / megabytes).clamp(0, 1);
    notifyListeners();
  }
}

class PodcastPage extends StatefulWidget {
  const PodcastPage({super.key});

  @override
  State<PodcastPage> createState() => _PodcastPageState();
}

class _PodcastPageState extends State<PodcastPage> {
  final _episodes = [
    Episode('The lighthouse keeper', 48),
    Episode('How bridges stay up', 210),
    Episode('A year without sugar', 164),
    Episode('Night trains are back', 182),
  ];
  late final Timer _downloads;
  late final StreamSubscription<DataUse> _watch;
  bool _hold = true;

  @override
  void initState() {
    super.initState();
    _watch = Metered.changes.listen((use) => _hold = use.shouldSave);
    _downloads = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _episodes
          .where((it) => !it.isDone && (!_hold || it.anyway))
          .firstOrNull
          ?.step();
    });
  }

  @override
  void dispose() {
    _downloads.cancel();
    _watch.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: MeteredBuilder(
            builder: (context, use, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                _Connection(use),
                const SizedBox(height: 28),
                Text(
                  'Downloads',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                for (final episode in _episodes)
                  _EpisodeRow(episode, hold: use.shouldSave),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Connection extends StatelessWidget {
  const _Connection(this.use);

  final DataUse use;

  @override
  Widget build(BuildContext context) {
    final (icon, title, text) = switch (use) {
      DataUse(saver: true) => (
        Icons.data_saver_on_rounded,
        'You are saving data',
        'Episodes wait until you ask for them.',
      ),
      DataUse(metered: true) => (
        Icons.signal_cellular_alt_rounded,
        'This connection costs money',
        'Episodes wait for free Wi-Fi.',
      ),
      DataUse(metered: false) => (
        Icons.wifi_rounded,
        'This connection is free',
        'New episodes download by themselves.',
      ),
      _ => (
        Icons.help_outline_rounded,
        'Offline, or nobody knows',
        'This device does not say what the connection costs.',
      ),
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: switch (use) {
          DataUse(shouldSave: true) => _amber,
          DataUse(metered: false) => _green,
          _ => const Color(0xFF4B5563),
        },
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 36),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              height: 1.15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 16)),
        ],
      ),
    );
  }
}

class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow(this.episode, {required this.hold});

  final Episode episode;
  final bool hold;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: episode,
    builder: (context, _) {
      final waits = hold && !episode.anyway && !episode.isDone;
      final status = switch (episode) {
        Episode(isDone: true) => 'Ready to play',
        _ when waits => 'Waits for free Wi-Fi',
        Episode(progress: 0) => 'Next in line',
        _ => 'Downloading',
      };
      return Container(
        constraints: const BoxConstraints(minHeight: 84),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    episode.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$status, ${episode.megabytes} MB',
                    style: TextStyle(
                      fontSize: 15,
                      color: waits ? _amber : const Color(0xFF4B5563),
                    ),
                  ),
                  if (episode.progress > 0 && !episode.isDone)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(
                        value: episode.progress,
                        color: waits ? _amber : _green,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
            if (episode.isDone)
              const Icon(
                Icons.play_circle_fill_rounded,
                color: _green,
                size: 36,
              )
            else if (waits)
              TextButton(
                onPressed: episode.downloadAnyway,
                child: const Text('Get it now'),
              ),
          ],
        ),
      );
    },
  );
}
