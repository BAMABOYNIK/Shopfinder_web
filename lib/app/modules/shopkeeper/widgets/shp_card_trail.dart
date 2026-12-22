import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'dart:math';

import 'package:flutter/material.dart';

class ShopCard extends StatelessWidget {
  const ShopCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      body: Center(
        child: Container(
          width: 340,
          height: 280,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.15),
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                /// SHOP IMAGE
                Positioned.fill(
                  bottom: 0,
                  child: StableNetworkImage(
                    "https://images.unsplash.com/photo-1604719312566-8912e9c8a213",
                    fit: BoxFit.cover,
                  ),
                ),

                /// DETAILS PANEL
                Positioned(
                  top: 80,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    color: Colors.white.withOpacity(.9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// SHOP NAME
                        const Text(
                          "Sharma Grocery Store",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Row(
                          children: const [
                            Icon(
                              Icons.location_on,
                              size: 16,
                              color: Colors.red,
                            ),
                            SizedBox(width: 4),
                            Text("Nagpur • 1.2 km away"),
                          ],
                        ),

                        const SizedBox(height: 6),

                        Row(
                          children: const [
                            Icon(Icons.star, size: 16, color: Colors.orange),
                            SizedBox(width: 4),
                            Text("4.6 Rating"),
                            SizedBox(width: 10),
                            Text("Open • 8AM - 10PM"),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                /// TENT ROOF
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SizedBox(
                    height: 80,
                    child: CustomPaint(painter: TentPainter()),
                  ),
                ),

                /// SHOP LOGO
                Positioned(
                  top: 40,
                  left: 16,
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: const Icon(Icons.store, size: 30),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint red = Paint()..color = Colors.red;

    Path path = Path();

    /// trapezoid shape
    path.moveTo(size.width * 0.15, 0);
    path.lineTo(size.width * 0.85, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, red);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class AnimatedShopCard extends StatefulWidget {
  const AnimatedShopCard({super.key});

  @override
  State<AnimatedShopCard> createState() => _AnimatedShopCardState();
}

class _AnimatedShopCardState extends State<AnimatedShopCard>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      body: Center(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            return Container(
              width: 340,
              height: 280,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(.15),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    /// SHOP IMAGE
                    Positioned.fill(
                      child: StableNetworkImage(
                        "https://images.unsplash.com/photo-1604719312566-8912e9c8a213",
                        fit: BoxFit.cover,
                      ),
                    ),

                    /// DETAILS PANEL
                    Positioned(
                      top: 80,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        color: Colors.white.withOpacity(.9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              "Sharma Grocery Store",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text("📍 Nagpur • 1.2 km"),
                            SizedBox(height: 6),
                            Text("⭐ 4.6   Open 8AM-10PM"),
                          ],
                        ),
                      ),
                    ),

                    /// ANIMATED TENT
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: SizedBox(
                        height: 80,
                        child: CustomPaint(
                          painter: AnimatedTentPainter(controller.value),
                        ),
                      ),
                    ),

                    /// SHOP ICON
                    const Positioned(
                      top: 40,
                      left: 16,
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.store, size: 30),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AnimatedTentPainter extends CustomPainter {
  final double animationValue;

  AnimatedTentPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    double stripeWidth = size.width / 12;

    for (int i = 0; i < 12; i++) {
      Paint paint = Paint()..color = i % 2 == 0 ? Colors.red : Colors.white;

      Path path = Path();

      for (double x = 0; x <= stripeWidth; x++) {
        double globalX = i * stripeWidth + x;

        double wave = sin((globalX / 40) + animationValue * 2 * pi) * 4;

        if (x == 0) {
          path.moveTo(globalX, wave);
        } else {
          path.lineTo(globalX, wave);
        }
      }

      path.lineTo(i * stripeWidth + stripeWidth, size.height);
      path.lineTo(i * stripeWidth, size.height);
      path.close();

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/*class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [

          /// TENT APPBAR
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: CustomPaint(
                painter: TentPainter(),
                child: const Center(
                  child: Text(
                    "Sharma Grocery",
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),

          /// SHOP DETAILS
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Shop Details",
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text("📍 Nagpur"),
                  Text("⭐ 4.6 rating"),
                  Text("Open 8AM - 10PM"),
                ],
              ),
            ),
          ),

          /// SHOP IMAGE
          SliverToBoxAdapter(
            child: StableNetworkImage(
              "https://images.unsplash.com/photo-1604719312566-8912e9c8a213",
              height: 250,
              fit: BoxFit.cover,
            ),
          ),

        ],
      ),
    );
  }
}
class TentPainter extends CustomPainter*/

class TentAppBarExample extends StatelessWidget {
  const TentAppBarExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          /// TENT APPBAR
          SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(
              painter: TentRoofPainter(),
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Text(
                    "My Shop",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),

          /// SHOP DETAILS
          Container(
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Shop Details",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Text("📍 Nagpur"),
                Text("⭐ 4.6 Rating"),
              ],
            ),
          ),

          /// SHOP IMAGE
          Expanded(
            child: StableNetworkImage(
              "https://images.unsplash.com/photo-1604719312566-8912e9c8a213",
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }
}

class TentRoofPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint =
        Paint()
          ..color = Colors.red
          ..style = PaintingStyle.fill;

    Path path = Path();

    path.moveTo(0, 60);

    /// left slope
    path.lineTo(size.width * .2, 20);

    /// top peak
    path.lineTo(size.width * .5, 0);

    /// right slope
    path.lineTo(size.width * .8, 20);

    path.lineTo(size.width, 60);

    /// bottom edge
    path.lineTo(size.width, size.height);

    path.lineTo(0, size.height);

    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
