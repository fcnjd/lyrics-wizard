/*
 * SPDX-License-Identifier: GPL-3.0-only
 * MuseScore-Studio-CLA-applies
 *
 * Copy Lyrics Down
 *
 * Headless, shortcut-driven companion to Lyrics Wizard. Copies the lyrics on
 * the topmost staff of the current range selection down to every lower staff
 * in the selection, in a single undoable step. Designed for screen-reader
 * users — no UI, no dialogs; assign a shortcut in Preferences and trigger it.
 */

import QtQuick 2.2
import MuseScore 3.0

MuseScore {
      version:  "1.0"
      description: "Copy lyrics from the top staff of the selection down to all lower staves."
      menuPath: "Plugins.Copy Lyrics Down" // Ignored in MuseScore 4

      // Parsed by MuseScore 4.4+ before the QML is loaded:
      //4.4 title: "Copy Lyrics Down"
      //4.4 thumbnailName: "lyrics-spells.png"
      //4.4 categoryCode: "composing-arranging-tools"

      requiresScore: true

      // Fallback for MuseScore 4.0–4.3, which ignores the //4.4 comments:
      Component.onCompleted: {
            if (mscoreMajorVersion == 4 && mscoreMinorVersion <= 3) {
                  title = "Copy Lyrics Down";
                  thumbnailName = "lyrics-spells.png";
                  categoryCode = "composing-arranging-tools";
            }
      }

      function exitPlugin() {
            (typeof(quit) === 'undefined' ? Qt.quit : quit)();
      }

      function snapshotSourceLyrics(sourceStaff, endTick) {
            var snapshot = [];
            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            c.staffIdx = sourceStaff;
            c.voice = 0;
            while (c.segment && c.tick < endTick) {
                  if (c.element && c.element.type === Element.CHORD) {
                        var chord = c.element;
                        for (var i = 0; i < chord.lyrics.length; i++) {
                              var l = chord.lyrics[i];
                              snapshot.push({
                                    tick: c.tick,
                                    text: l.text,
                                    syllabic: l.syllabic,
                                    verse: l.verse,
                                    ticksNum: l.lyricTicks ? l.lyricTicks.numerator : 0,
                                    ticksDen: l.lyricTicks ? l.lyricTicks.denominator : 1
                              });
                        }
                  }
                  c.next();
            }
            return snapshot;
      }

      function applyToStaff(byTick, targetStaff, endTick) {
            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            c.staffIdx = targetStaff;
            c.voice = 0;
            while (c.segment && c.tick < endTick) {
                  if (c.element && c.element.type === Element.CHORD) {
                        var chord = c.element;
                        for (var j = chord.lyrics.length - 1; j >= 0; j--) {
                              chord.remove(chord.lyrics[j]);
                        }
                        var entries = byTick[c.tick];
                        if (entries) {
                              for (var m = 0; m < entries.length; m++) {
                                    var e = entries[m];
                                    var lyr = newElement(Element.LYRICS);
                                    lyr.text     = e.text;
                                    lyr.syllabic = e.syllabic;
                                    lyr.verse    = e.verse;
                                    if (e.ticksNum > 0) {
                                          lyr.lyricTicks = fraction(e.ticksNum, e.ticksDen);
                                    }
                                    chord.add(lyr);
                              }
                        }
                  }
                  c.next();
            }
      }

      onRun: {
            if (!curScore) { exitPlugin(); return; }

            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            if (!c.segment) { exitPlugin(); return; }    // no range selection
            var startStaff = c.staffIdx;

            c.rewind(2); // SELECTION_END
            // When the selection extends to the end of the score, rewind(2)
            // leaves cursor.tick === 0 — guard with lastSegment.tick + 1.
            var endTick = (c.tick === 0) ? curScore.lastSegment.tick + 1 : c.tick;
            var endStaff = c.staffIdx;

            var topStaff    = Math.min(startStaff, endStaff);
            var bottomStaff = Math.max(startStaff, endStaff);

            if (topStaff === bottomStaff) { exitPlugin(); return; }   // single staff

            var snapshot = snapshotSourceLyrics(topStaff, endTick);
            if (snapshot.length === 0) { exitPlugin(); return; }      // nothing to copy

            var byTick = {};
            for (var k = 0; k < snapshot.length; k++) {
                  var s = snapshot[k];
                  if (!byTick[s.tick]) byTick[s.tick] = [];
                  byTick[s.tick].push(s);
            }

            curScore.startCmd();
            for (var staff = topStaff + 1; staff <= bottomStaff; staff++) {
                  applyToStaff(byTick, staff, endTick);
            }
            curScore.endCmd();

            exitPlugin();
      }
}
