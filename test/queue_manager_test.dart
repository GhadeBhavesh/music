import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music/core/queue/queue_manager.dart';
import 'package:music/models/song.dart';

Song _song(int id, {bool hasPreview = true}) {
  return Song(
    id: id,
    title: 'Track $id',
    artist: 'Artist $id',
    album: 'Album $id',
    previewUrl: hasPreview ? 'https://example.com/preview_$id.m4a' : null,
  );
}

void main() {
  group('QueueManager', () {
    late QueueManager queue;
    late List<Song> tracks;

    setUp(() {
      queue = QueueManager(random: Random(42));
      tracks = [_song(1), _song(2), _song(3), _song(4)];
    });

    test('Rule 1: setQueue sets queue to list starting at tapped song', () {
      final result = queue.setQueue(tracks, 1);

      expect(result.song?.id, 2);
      expect(result.shouldRestart, isTrue);
      expect(queue.currentIndex, 1);
      expect(queue.queue.map((s) => s.id).toList(), [1, 2, 3, 4]);
    });

    test('Rule 2: previous restarts current song if > 3s played', () {
      queue.setQueue(tracks, 2); // Track 3
      final result = queue.previous(const Duration(seconds: 4));

      expect(result.song?.id, 3);
      expect(result.shouldRestart, isTrue);
      expect(queue.currentIndex, 2);
    });

    test('Rule 2: previous goes to previous song if <= 3s played', () {
      queue.setQueue(tracks, 2); // Track 3
      final result = queue.previous(const Duration(seconds: 3));

      expect(result.song?.id, 2);
      expect(result.shouldRestart, isTrue);
      expect(queue.currentIndex, 1);
    });

    test('Rule 3: Repeat Off stops at end of last song', () {
      queue.setQueue(tracks, 3); // Track 4 (last)
      queue.setRepeatMode(RepeatMode.off);

      final result = queue.next(isAutoAdvance: true);
      expect(result.song, isNull);
      expect(result.stopped, isTrue);
    });

    test('Rule 3: Repeat All wraps to first song after last song', () {
      queue.setQueue(tracks, 3); // Track 4 (last)
      queue.setRepeatMode(RepeatMode.all);

      final result = queue.next(isAutoAdvance: true);
      expect(result.song?.id, 1);
      expect(result.shouldRestart, isTrue);
      expect(queue.currentIndex, 0);
    });

    test(
      'Rule 3: Repeat One replays current on completion, but manual Next advances',
      () {
        queue.setQueue(tracks, 1); // Track 2
        queue.setRepeatMode(RepeatMode.one);

        final autoResult = queue.next(isAutoAdvance: true);
        expect(autoResult.song?.id, 2);
        expect(autoResult.shouldRestart, isTrue);
        expect(queue.currentIndex, 1);

        final manualResult = queue.next(isAutoAdvance: false);
        expect(manualResult.song?.id, 3);
        expect(manualResult.shouldRestart, isTrue);
        expect(queue.currentIndex, 2);
      },
    );

    test(
      'Rule 4: Shuffle on keeps current song playing and plays remaining without repeats; Shuffle off restores original order from current song',
      () {
        queue.setQueue(tracks, 1); // Track 2
        queue.setShuffle(true);

        expect(queue.currentSong?.id, 2);
        expect(queue.currentIndex, 0);
        expect(queue.queue.length, 4);
        expect(queue.queue.map((s) => s.id).toSet(), {1, 2, 3, 4});

        // Advance through remaining 3 songs without repeats
        final seen = <int>{queue.currentSong!.id};
        for (var i = 0; i < 3; i++) {
          final step = queue.next(isAutoAdvance: true);
          expect(step.song, isNotNull);
          expect(seen.contains(step.song!.id), isFalse);
          seen.add(step.song!.id);
        }
        expect(seen, {1, 2, 3, 4});

        // Turn shuffle off while on the current song
        final currentId = queue.currentSong!.id;
        queue.setShuffle(false);
        expect(queue.queue.map((s) => s.id).toList(), [1, 2, 3, 4]);
        expect(queue.currentSong?.id, currentId);
        expect(queue.currentIndex, tracks.indexWhere((s) => s.id == currentId));
      },
    );

    test(
      'Rule 5: Removing currently playing song moves to next song, or stops if none',
      () {
        queue.setQueue([_song(1), _song(2)], 0); // Playing Track 1

        final step1 = queue.removeAt(0);
        expect(step1, isNotNull);
        expect(step1!.song?.id, 2);
        expect(step1.stopped, isFalse);
        expect(queue.currentIndex, 0);

        final step2 = queue.removeAt(0);
        expect(step2, isNotNull);
        expect(step2!.song, isNull);
        expect(step2.stopped, isTrue);
        expect(queue.isEmpty, isTrue);
      },
    );

    test('Rule 6: Songs without preview URL are skipped by Next/auto-advance', () {
      final mixed = [
        _song(1, hasPreview: true),
        _song(2, hasPreview: false),
        _song(3, hasPreview: false),
        _song(4, hasPreview: true),
      ];
      queue.setQueue(mixed, 0);

      final step = queue.next(isAutoAdvance: true);
      expect(step.song?.id, 4);
      expect(queue.currentIndex, 3);
    });

    test('clearUpcoming and reorderUpcoming update upcoming songs accurately', () {
      queue.setQueue(tracks, 0); // Playing Track 1, upcoming: 2, 3, 4
      queue.reorderUpcoming(0, 3); // Move Track 2 to end -> 1, 3, 4, 2
      expect(queue.upcomingSongs.map((s) => s.id).toList(), [3, 4, 2]);

      queue.clearUpcoming();
      expect(queue.upcomingSongs, isEmpty);
      expect(queue.queue.map((s) => s.id).toList(), [1]);
    });
  });
}
