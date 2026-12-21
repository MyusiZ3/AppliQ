import 'package:flutter/material.dart';

class SwipeableTabController extends PageController {
  SwipeableTabController() : super(keepPage: false);

  double get progress {
    if (!hasClients || !position.hasPixels || !position.hasContentDimensions) {
      return initialPage.toDouble();
    }
    return (page ?? initialPage.toDouble()).clamp(0.0, 1.0);
  }

  void select(BuildContext context, int index) {
    if (!hasClients) return;
    if ((progress - index).abs() <= .001 &&
        !position.isScrollingNotifier.value) {
      return;
    }
    animateToPage(
      index,
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 200 : 360,
      ),
      curve: Curves.easeInOutCubic,
    );
  }
}

class SwipeableTabView extends StatelessWidget {
  const SwipeableTabView({
    super.key,
    required this.controller,
    required this.itemBuilder,
  });

  final SwipeableTabController controller;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => PageView.builder(
        controller: controller,
        physics: const ClampingScrollPhysics(),
        allowImplicitScrolling: true,
        itemCount: 2,
        itemBuilder: itemBuilder,
      );
}
