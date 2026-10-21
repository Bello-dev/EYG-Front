import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

VideoPlayerController createModuleVideoController({
  required String remoteUrl,
  String? localPath,
}) => VideoPlayerController.networkUrl(Uri.parse(remoteUrl));

Future<Duration?> setModuleAudioSource({
  required AudioPlayer player,
  required String remoteUrl,
  String? localPath,
}) => player.setUrl(remoteUrl);
