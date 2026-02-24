import 'package:audioplayers/audioplayers.dart';

class RamadanAudioService {
  final AudioPlayer _audioPlayer = AudioPlayer();
  // Using the requested file
  final String _soundPath = 'audio/4005.mp3';

  Future<void> playRamadanSound() async {
    // Stop any existing playback first
    await stopSound();
    // Set source and play
    await _audioPlayer.play(AssetSource(_soundPath));
  }

  Future<void> stopSound() async {
    await _audioPlayer.stop();
  }

  void dispose() {
    _audioPlayer.dispose();
  }
}
