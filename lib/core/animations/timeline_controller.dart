import 'master_timeline.dart';

/// Screen-level timeline chalane wala helper — duplicate play/navigation
/// rokta hai, dispose par sab band.
class TimelineController {
  TimelineController(this.timeline);

  final MasterTimeline timeline;
  bool _started = false;
  bool _navigated = false;

  Future<void> start({void Function()? onComplete}) async {
    if (_started) return;
    _started = true;
    await timeline.play();
    if (timeline.isCompleted && !_navigated) {
      _navigated = true;
      onComplete?.call();
    }
  }

  /// Skip dabane par — timeline band, navigation ek hi baar.
  void skip(void Function() navigate) {
    timeline.stop();
    if (_navigated) return;
    _navigated = true;
    navigate();
  }

  void dispose() => timeline.dispose();
}
