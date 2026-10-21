import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

VideoPlayerController createModuleVideoController({
  required String remoteUrl,
  String? localPath,
}) {
  final path = localPath?.trim();
  if (path != null && path.isNotEmpty) {
    return VideoPlayerController.file(File(path));
  }
  return VideoPlayerController.networkUrl(Uri.parse(remoteUrl));
}

Future<Duration?> setModuleAudioSource({
  required AudioPlayer player,
  required String remoteUrl,
  String? localPath,
}) {
  final path = localPath?.trim();
  if (path != null && path.isNotEmpty) {
    return player.setFilePath(path);
  }
  return player.setUrl(remoteUrl);
}
