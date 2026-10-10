abstract final class YakriMotion {
  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 360);
  static const routeForward = Duration(milliseconds: 420);
  static const routeReverse = Duration(milliseconds: 170);
  static const routeEnterOffset = 18.0;
  static const routeExitOffset = -8.0;
  static const routeEnterScale = 0.992;
  static const routeExitScale = 0.994;
  static const routeTotal = Duration(milliseconds: 590);
  static const phaseOutEnd = 170 / 590;
  static const contentSwap = Duration(milliseconds: 380);
  static const contentEnterOffset = 10.0;
  static const brandHero = Duration(milliseconds: 1500);
  static const reducedMotion = Duration(milliseconds: 280);
  static const homeSection = Duration(milliseconds: 560);
  static const homePanel = Duration(milliseconds: 520);
  static const homeStaggerMs = 55;
  static const homeSectionOffset = 22.0;
  static const homePanelOffset = 16.0;
  static const homePanelScale = .985;
}
