import 'package:shopfinder/app/config/app_branding.dart';
import 'dart:ui' as ui;

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../utils/app_colors.dart';
import 'referral_card_jpeg.dart';
import 'referral_card_browser_download_stub.dart'
    if (dart.library.js_interop) 'referral_card_browser_download_web.dart'
    as browser_download;

/// The card itself is wrapped in a RepaintBoundary so downloading saves the
/// complete branded design (not the download button or surrounding screen).
class ReferralDownloadCard extends StatefulWidget {
  const ReferralDownloadCard({
    super.key,
    required this.referralCode,
    required this.referralLink,
    required this.hasShop,
    required this.displayName,
  });

  final String referralCode;
  final String referralLink;
  final bool hasShop;
  final String displayName;

  @override
  State<ReferralDownloadCard> createState() => _ReferralDownloadCardState();
}

class _ReferralDownloadCardState extends State<ReferralDownloadCard> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isSaving = false;

  Future<void> _downloadCard() async {
    if (_isSaving || widget.referralCode.isEmpty || widget.referralLink.isEmpty) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      // Finish the current frame before taking a snapshot of the card.
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _cardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Referral card is not ready to save');
      }

      // A high-resolution QR is important for reliable scanning after sharing.
      final image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData;
      try {
        byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (byteData == null) {
        throw StateError('Could not generate the referral card image');
      }

      final codeForFile = widget.referralCode.replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '',
      );
      // Capture at 3x resolution, then export a real JPEG (not PNG bytes
      // renamed as .jpg). 4:4:4 chroma keeps the QR edges sharp.
      final jpegBytes = await compute(
        encodeReferralCardJpeg,
        byteData.buffer.asUint8List(),
      );
      browser_download.downloadReferralCardInBrowser(
        jpegBytes,
        filename: '${AppBranding.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}_Referral_${codeForFile}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Referral QR card downloaded as JPEG.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not download referral card: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.referralCode.isEmpty || widget.referralLink.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Text(
          'Your referral QR will be available when your referral code loads.',
          textAlign: TextAlign.center,
        ),
      );
    }

    final name = widget.displayName.trim().isNotEmpty
        ? widget.displayName.trim()
        : (widget.hasShop ? 'My Shop' : '${AppBranding.name} User');

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: _cardKey,
              // The opaque white outer frame is included in the downloaded JPEG.
              // It also prevents transparent/black corners in JPEG exports.
              child: Container(
                key: const ValueKey('referral_card_white_frame'),
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.all(7),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        AppBranding.name,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 7),
                      if (widget.hasShop) ...[
                        const Text(
                          'Welcome to,',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      // Customers see their name below the app name; shop owners
                      // see "Welcome to," followed by the actual shop name.
                      AutoSizeText(
                        name,
                        maxLines: 3,
                        minFontSize: 15,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: QrImageView(
                            data: widget.referralLink,
                            version: QrVersions.auto,
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                            backgroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          'Referral Code: ${widget.referralCode}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _downloadCard,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded),
                label: Text(_isSaving ? 'Preparing JPEG...' : 'Download QR Card'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primary.withOpacity(0.65),
                  disabledForegroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
