import 'package:video_player/video_player.dart';

/// image_picker_for_web provides blob: URLs for picked local videos.
VideoPlayerController createLocalProductVideoController(String path) =>
    VideoPlayerController.networkUrl(Uri.parse(path));
