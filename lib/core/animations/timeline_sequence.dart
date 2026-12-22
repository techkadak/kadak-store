import 'timeline_track.dart';

/// Tracks ka validated collection — IDs unique, sab duration ke andar.
class TimelineSequence {
  TimelineSequence({
    required this.duration,
    List<TimelineTrack> tracks = const [],
  }) : _tracks = {} {
    for (final track in tracks) {
      add(track);
    }
  }

  final Duration duration;
  final Map<String, TimelineTrack> _tracks;

  List<TimelineTrack> get tracks => List.unmodifiable(_tracks.values);

  void add(TimelineTrack track) {
    track.validate(duration);
    if (_tracks.containsKey(track.id)) {
      throw ArgumentError('Duplicate track id: ${track.id}');
    }
    _tracks[track.id] = track;
  }

  TimelineTrack? operator [](String id) => _tracks[id];

  double valueFor(String id, Duration position, {bool reducedMotion = false}) {
    final track = _tracks[id];
    if (track == null) return 0.0;
    if (reducedMotion && track.decorative) {
      // Decorative band — lekin final state dikhna chahiye, blank nahi.
      return position >= track.end ? 1.0 : 0.0;
    }
    return track.progressAt(position);
  }
}
