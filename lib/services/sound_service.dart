import 'package:audioplayers/audioplayers.dart';
import 'storage_service.dart';

class SoundService {
  static final SoundService instance = SoundService._();
  SoundService._();

  final AudioPlayer _bgm = AudioPlayer();
  final List<AudioPlayer> _sfx = List.generate(6, (_) => AudioPlayer());
  int _idx = 0;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    try {
      await _bgm.setReleaseMode(ReleaseMode.loop);
      for (final p in _sfx) {
        await p.setReleaseMode(ReleaseMode.stop);
      }
      await startBgm();
    } catch (_) {}
  }

  Future<void> startBgm() async {
    try {
      final vol = StorageService.instance.progress.musicVolume;
      await _bgm.setVolume(vol.clamp(0.0, 1.0));
      await _bgm.play(AssetSource('audio/bgm_medieval.wav'));
    } catch (_) {}
  }

  Future<void> syncVolumes() async {
    try {
      await _bgm.setVolume(
          StorageService.instance.progress.musicVolume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  void playSfx(String file, {double scale = 1.0}) {
    final vol =
        (StorageService.instance.progress.sfxVolume * scale).clamp(0.0, 1.0);
    if (vol <= 0.01) return;
    final p = _sfx[_idx];
    _idx = (_idx + 1) % _sfx.length;
    try {
      p.stop().then((_) {
        p.setVolume(vol);
        p.play(AssetSource('audio/$file'));
      });
    } catch (_) {}
  }
}
