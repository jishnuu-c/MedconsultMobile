import 'package:flutter/material.dart';

class ZoomableImageViewer extends StatelessWidget {
  final String imageUrl;
  const ZoomableImageViewer({Key? key, required this.imageUrl})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Hero(
        tag: imageUrl,
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5.0,
          clipBehavior: Clip.none,
          // SizedBox.expand forces the child to fill the entire viewport
          // (screen), instead of the Image sizing itself to its own
          // intrinsic/natural size. Without this, InteractiveViewer only
          // has a small box to work with (the image's natural size) and
          // zoom/pan stays confined inside that small box instead of
          // covering the full screen.
          child: SizedBox.expand(
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void openZoomableImage(BuildContext context, String imageUrl) {
  Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, __, ___) => ZoomableImageViewer(imageUrl: imageUrl),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}
