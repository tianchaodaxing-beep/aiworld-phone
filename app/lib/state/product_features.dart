/// Features excluded from AI世界手机端 phase one.
abstract final class ProductFeatures {
  /// The companion (伙伴小屋) and the desktop pets: one switch for both, off.
  /// While it is off it wins over what a person saved before (a companion
  /// start-up mode, a chosen pet); nothing saved is deleted, so turning it back
  /// on is this one line.
  static const _companionAndPets = false;

  static bool get companion => _companionAndPets;
  static bool get forum => false;
  static bool get hostedSharing => false;
  static bool get pets => _companionAndPets;
  static bool get pluginMarket => false;
  static bool get relay => false;
  static bool get selfAdb => false;

  static bool workshop([Uri? origin]) => pluginMarket && origin != null;
}
