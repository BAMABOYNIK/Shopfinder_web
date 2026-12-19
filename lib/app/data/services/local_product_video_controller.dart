import 'package:video_player/video_player.dart';
import 'local_product_video_controller_native.dart'
    if (dart.library.js_interop) 'local_product_video_controller_web.dart'
    as platform;

/// A selected XFile has an OS file path on native targets, but a blob URL on
/// Flutter Web. Use the matching video_player constructor for each platform.
VideoPlayerController createLocalProductVideoController(String path) =>
    platform.createLocalProductVideoController(path);
