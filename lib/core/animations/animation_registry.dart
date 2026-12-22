import 'master_timeline.dart';

/// Chal rahe timelines ka registry — screen band hote hi sab dispose,
/// background mein abandoned animation nahi chalti.
class AnimationRegistry {
  AnimationRegistry._();
  static final AnimationRegistry instance = AnimationRegistry._();

  final Map<String, MasterTimeline> _timelines = {};

  void register(String screenId, MasterTimeline timeline) {
    _timelines[screenId]?.dispose();
    _timelines[screenId] = timeline;
  }

  void unregister(String screenId) {
    _timelines.remove(screenId)?.dispose();
  }

  int get activeCount => _timelines.length;
}
