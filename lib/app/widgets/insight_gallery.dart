import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InsightGalleryStrip extends StatelessWidget {
  final List<String> images;
  final String title;
  final bool showTitle;
  final double height;
  final double itemWidth;
  final EdgeInsetsGeometry padding;

  const InsightGalleryStrip({
    super.key,
    required this.images,
    this.title = 'Insights',
    this.showTitle = true,
    this.height = 156,
    this.itemWidth = 220,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  Widget build(BuildContext context) {
    final validImages = images.where((url) => url.trim().isNotEmpty).toList();
    if (validImages.isEmpty) return const SizedBox.shrink();

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showTitle) ...[
            Padding(
              padding: padding,
              child: Row(
                children: [
                  const Icon(Icons.photo_library_outlined, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF171717),
                      ),
                    ),
                  ),
                  Text(
                    '${validImages.length} photos',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: height,
            child: ListView.separated(
              padding: padding,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: validImages.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final url = validImages[index];
                return Semantics(
                  button: true,
                  label: 'Open insight photo ${index + 1} of ${validImages.length}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => openInsightViewer(
                      context,
                      validImages,
                      initialIndex: index,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: itemWidth,
                        height: height,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: url,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: const Color(0xFFF1F3F5),
                                alignment: Alignment.center,
                                child: const CircularProgressIndicator(strokeWidth: 2),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: const Color(0xFFF1F3F5),
                                alignment: Alignment.center,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(.58),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.zoom_out_map_rounded,
                                  color: Colors.white,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> openInsightViewer(
  BuildContext context,
  List<String> images, {
  int initialIndex = 0,
}) async {
  final validImages = images.where((url) => url.trim().isNotEmpty).toList();
  if (validImages.isEmpty) return;

  final safeIndex = initialIndex.clamp(0, validImages.length - 1).toInt();
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _InsightViewerPage(
        images: validImages,
        initialIndex: safeIndex,
      ),
    ),
  );
}

class _InsightViewerPage extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _InsightViewerPage({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_InsightViewerPage> createState() => _InsightViewerPageState();
}

class _InsightViewerPageState extends State<_InsightViewerPage> {
  late final PageController _pageController;
  late int _index;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                physics: _isZoomed
                    ? const NeverScrollableScrollPhysics()
                    : const BouncingScrollPhysics(),
                itemCount: widget.images.length,
                onPageChanged: (value) => setState(() {
                  _index = value;
                  _isZoomed = false;
                }),
                itemBuilder: (_, index) {
                  return _ZoomableInsightImage(
                    imageUrl: widget.images[index],
                    onZoomChanged: (zoomed) {
                      if (index != _index || zoomed == _isZoomed) return;
                      setState(() => _isZoomed = zoomed);
                    },
                  );
                },
              ),
              Positioned(
                left: 12,
                top: 10,
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withOpacity(.45),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              Positioned(
                top: 17,
                left: 72,
                right: 72,
                child: Text(
                  '${_index + 1} / ${widget.images.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (widget.images.length > 1 && widget.images.length <= 12)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 18,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      widget.images.length.clamp(0, 12).toInt(),
                      (dot) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: dot == _index ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: dot == _index ? Colors.white : Colors.white38,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoomableInsightImage extends StatefulWidget {
  final String imageUrl;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomableInsightImage({
    required this.imageUrl,
    required this.onZoomChanged,
  });

  @override
  State<_ZoomableInsightImage> createState() => _ZoomableInsightImageState();
}

class _ZoomableInsightImageState extends State<_ZoomableInsightImage> {
  final TransformationController _transformationController =
      TransformationController();
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_handleTransform);
  }

  void _handleTransform() {
    final zoomed = _transformationController.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_handleTransform);
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InteractiveViewer(
        transformationController: _transformationController,
        minScale: 1,
        maxScale: 5,
        panEnabled: _zoomed,
        clipBehavior: Clip.none,
        child: CachedNetworkImage(
          imageUrl: widget.imageUrl,
          fit: BoxFit.contain,
          width: double.infinity,
          placeholder: (_, __) => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          errorWidget: (_, __, ___) => const Center(
            child: Icon(
              Icons.broken_image_outlined,
              color: Colors.white70,
              size: 58,
            ),
          ),
        ),
      ),
    );
  }
}

