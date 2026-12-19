/*
 * SPDX-License-Identifier: GPL-3.0-only
 * MuseScore-Studio-CLA-applies
 *
 * Split Lyrics
 *
 * Headless, shortcut-driven companion to Lyrics Wizard. Within a range
 * selection, fills eligible lyric-free chord onsets from the closest staff
 * with lyrics at the same rhythmic position. Existing lyrics, ties, explicit
 * melismas, and lyric-bearing slurs in the selection are not changed.
 */

import QtQuick 2.2
import MuseScore 3.0

MuseScore {
      version:  "1.1"
      description: "Fill lyric-free chord onsets while preserving recognized vocal continuations."
      menuPath: "Plugins.Split Lyrics" // Ignored in MuseScore 4

      // Parsed by MuseScore 4.4+ before the QML is loaded:
      //4.4 title: "Split Lyrics"
      //4.4 thumbnailName: "lyrics-spells.png"
      //4.4 categoryCode: "composing-arranging-tools"

      requiresScore: true

      // Fallback for MuseScore 4.0–4.3, which ignores the //4.4 comments:
      Component.onCompleted: {
            if (mscoreMajorVersion == 4 && mscoreMinorVersion <= 3) {
                  title = "Split Lyrics";
                  thumbnailName = "lyrics-spells.png";
                  categoryCode = "composing-arranging-tools";
            }
      }

      function exitPlugin() {
            (typeof(quit) === 'undefined' ? Qt.quit : quit)();
      }

      function tickValue(value) {
            if (!value) {
                  return 0;
            }
            if (typeof(value.ticks) !== 'undefined') {
                  return value.ticks;
            }
            return 0;
      }

      function addSelectedLyricSlurs(protectedSpans, staff, voice, startTick, endTick) {
            // MuseScore 4.6+ exposes range-selected slurs as spanners (or
            // spanner segments). A slur beginning on a lyric-bearing chord is
            // a vocal continuation until and including its final note.
            if (!curScore.selection || typeof(curScore.selection.elements) === 'undefined') {
                  return;
            }
            var elements = curScore.selection.elements;
            for (var i = 0; i < elements.length; i++) {
                  var element = elements[i];
                  var slur = null;
                  if (element.type === Element.SLUR) {
                        slur = element;
                  } else if (typeof(Element.SLUR_SEGMENT) !== 'undefined'
                              && element.type === Element.SLUR_SEGMENT
                              && element.spanner && element.spanner.type === Element.SLUR) {
                        slur = element.spanner;
                  }
                  if (!slur) {
                        continue;
                  }

                  var startElement = slur.startElement;
                  if (startElement && startElement.type === Element.NOTE) {
                        startElement = startElement.parent;
                  }
                  if (!startElement || startElement.type !== Element.CHORD
                              || startElement.staffIdx !== staff || startElement.voice !== voice
                              || startElement.lyrics.length === 0) {
                        continue;
                  }

                  var spanStart = tickValue(slur.spannerTick);
                  var spanDuration = tickValue(slur.spannerTicks);
                  var spanEnd = spanStart + spanDuration;
                  if (spanDuration > 0 && spanStart < endTick && spanEnd > startTick) {
                        protectedSpans.push({
                              startTick: spanStart,
                              endTick: spanEnd,
                              includeEnd: true
                        });
                  }
            }
      }

      function snapshotLyrics(staff, voice, startTick, endTick) {
            var byTick = {};
            var protectedSpans = [];
            var c = curScore.newCursor();
            // Start at the score's beginning so a melisma that began before
            // the selection still protects its continuation notes within it.
            c.rewind(0); // SCORE_START
            c.staffIdx = staff;
            c.voice = voice;

            while (c.segment && c.tick < endTick) {
                  if (c.element && c.element.type === Element.CHORD && c.element.lyrics.length > 0) {
                        var entries = [];
                        var chord = c.element;
                        for (var i = 0; i < chord.lyrics.length; i++) {
                              var lyric = chord.lyrics[i];
                              var ticksNum = lyric.lyricTicks ? lyric.lyricTicks.numerator : 0;
                              var ticksDen = lyric.lyricTicks ? lyric.lyricTicks.denominator : 1;
                              var durationTicks = tickValue(lyric.lyricTicks);
                              if (durationTicks > 0) {
                                    var endOfMelisma = c.tick + durationTicks;
                                    if (endOfMelisma > startTick) {
                                          protectedSpans.push({
                                                startTick: c.tick,
                                                endTick: endOfMelisma,
                                                includeEnd: false
                                          });
                                    }
                              }
                              if (c.tick >= startTick) {
                                    entries.push({
                                          text: lyric.text,
                                          syllabic: lyric.syllabic,
                                          verse: lyric.verse,
                                          ticksNum: ticksNum,
                                          ticksDen: ticksDen
                                    });
                              }
                        }
                        if (entries.length > 0) {
                              byTick[c.tick] = entries;
                        }
                  }
                  c.next();
            }
            addSelectedLyricSlurs(protectedSpans, staff, voice, startTick, endTick);
            return {
                  lyricsByTick: byTick,
                  protectedSpans: protectedSpans
            };
      }

      function nearestLyrics(lyricsByStaff, targetStaff, tick, topStaff, bottomStaff) {
            for (var distance = 1; distance <= bottomStaff - topStaff; distance++) {
                  // Check above first so an equal-distance tie always uses it.
                  var above = targetStaff - distance;
                  if (above >= topStaff && lyricsByStaff[above].lyricsByTick[tick]) {
                        return lyricsByStaff[above].lyricsByTick[tick];
                  }

                  var below = targetStaff + distance;
                  if (below <= bottomStaff && lyricsByStaff[below].lyricsByTick[tick]) {
                        return lyricsByStaff[below].lyricsByTick[tick];
                  }
            }
            return null;
      }

      function isCoveredByExistingLyric(staffLyrics, tick) {
            for (var i = 0; i < staffLyrics.protectedSpans.length; i++) {
                  var span = staffLyrics.protectedSpans[i];
                  if (tick > span.startTick
                              && (tick < span.endTick || (span.includeEnd && tick === span.endTick))) {
                        return true;
                  }
            }
            return false;
      }

      function isTieContinuation(chord) {
            if (!chord.notes || chord.notes.length === 0) {
                  return false;
            }
            for (var i = 0; i < chord.notes.length; i++) {
                  if (!chord.notes[i].tieBack) {
                        return false;
                  }
            }
            return true;
      }

      function planFill(staff, endTick, lyricsByStaff, topStaff, bottomStaff) {
            var byTick = {};
            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            c.staffIdx = staff;
            c.voice = 0;

            while (c.segment && c.tick < endTick) {
                  if (c.element && c.element.type === Element.CHORD && c.element.lyrics.length === 0
                              && !isTieContinuation(c.element)
                              && !isCoveredByExistingLyric(lyricsByStaff[staff], c.tick)) {
                        var entries = nearestLyrics(lyricsByStaff, staff, c.tick, topStaff, bottomStaff);
                        if (entries) {
                              byTick[c.tick] = entries;
                        }
                  }
                  c.next();
            }
            return byTick;
      }

      function applyFill(staff, endTick, byTick) {
            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            c.staffIdx = staff;
            c.voice = 0;

            while (c.segment && c.tick < endTick) {
                  var entries = byTick[c.tick];
                  if (entries && c.element && c.element.type === Element.CHORD && c.element.lyrics.length === 0) {
                        var chord = c.element;
                        for (var i = 0; i < entries.length; i++) {
                              var entry = entries[i];
                              var lyric = newElement(Element.LYRICS);
                              lyric.text = entry.text;
                              lyric.syllabic = entry.syllabic;
                              lyric.verse = entry.verse;
                              if (entry.ticksNum > 0) {
                                    lyric.lyricTicks = fraction(entry.ticksNum, entry.ticksDen);
                              }
                              chord.add(lyric);
                        }
                  }
                  c.next();
            }
      }

      onRun: {
            if (!curScore) { exitPlugin(); return; }

            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            if (!c.segment) { exitPlugin(); return; } // no range selection
            var startStaff = c.staffIdx;
            var startTick = c.tick;

            c.rewind(2); // SELECTION_END
            // When the selection extends to the end of the score, rewind(2)
            // leaves cursor.tick === 0 — guard with lastSegment.tick + 1.
            var endTick = (c.tick === 0) ? curScore.lastSegment.tick + 1 : c.tick;
            var endStaff = c.staffIdx;
            var topStaff = Math.min(startStaff, endStaff);
            var bottomStaff = Math.max(startStaff, endStaff);

            if (topStaff === bottomStaff) { exitPlugin(); return; }

            // Snapshot every donor before planning or applying changes. This
            // prevents filled chords from becoming sources during this run.
            var lyricsByStaff = {};
            for (var staff = topStaff; staff <= bottomStaff; staff++) {
                  lyricsByStaff[staff] = snapshotLyrics(staff, 0, startTick, endTick);
            }

            var fillByStaff = {};
            var fillCount = 0;
            for (staff = topStaff; staff <= bottomStaff; staff++) {
                  fillByStaff[staff] = planFill(staff, endTick, lyricsByStaff, topStaff, bottomStaff);
                  for (var tick in fillByStaff[staff]) {
                        fillCount++;
                  }
            }

            if (fillCount === 0) { exitPlugin(); return; }

            curScore.startCmd();
            for (staff = topStaff; staff <= bottomStaff; staff++) {
                  applyFill(staff, endTick, fillByStaff[staff]);
            }
            curScore.endCmd();

            exitPlugin();
      }
}
