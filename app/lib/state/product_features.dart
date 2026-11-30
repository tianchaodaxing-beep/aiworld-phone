/// Features excluded from AI世界手机端 phase one.
abstract final class ProductFeatures {
  static bool get companion => false;
  static bool get forum => false;
  static bool get hostedSharing => false;
  static bool get pets => false;
  static bool get pluginMarket => false;
  static bool get relay => false;
  static bool get selfAdb => false;

  static bool workshop([Uri? origin]) => pluginMarket && origin != null;
}
