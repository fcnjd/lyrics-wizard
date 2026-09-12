/*
 * SPDX-License-Identifier: GPL-3.0-only
 * MuseScore-Studio-CLA-applies
 *
 * Reduce to Verse 2
 *
 * Headless, shortcut-driven companion plugin. Within the current range
 * selection, keeps only the verse 2 lyrics, deletes every other verse, and
 * renumbers the kept lyrics down to verse 1 — all in a single undoable step.
 * Designed for screen-reader users — no UI, no dialogs; assign a shortcut in
 * Preferences and trigger it.
 *
 * Intended for laying verses out sequentially (e.g. for a singing-voice
 * synthesizer, which sings only the first verse line). Write the passage out
 * once per verse, then on each copy select the whole passage (all staves) and
 * press the "Reduce to Verse k" shortcut for the verse that copy should sing.
 *
 * Safety: if the selection contains no verse 2 lyrics at all, nothing is
 * changed (so an accidental wrong shortcut won't wipe the other verses).
 */

import QtQuick 2.2
import MuseScore 3.0

MuseScore {
      version:  "1.0"
      description: "Within the selection, keep only verse 2, delete the other verses, and renumber it to verse 1."
      menuPath: "Plugins.Reduce to Verse 2" // Ignored in MuseScore 4

      // Parsed by MuseScore 4.4+ before the QML is loaded:
      //4.4 title: "Reduce to Verse 2"
      //4.4 thumbnailName: "lyrics-spells.png"
      //4.4 categoryCode: "composing-arranging-tools"

      requiresScore: true

      // The verse to keep, 0-indexed internally (verse 2 is stored as 1).
      property int targetVerse: 1

      // Fallback for MuseScore 4.0–4.3, which ignores the //4.4 comments:
      Component.onCompleted: {
            if (mscoreMajorVersion == 4 && mscoreMinorVersion <= 3) {
                  title = "Reduce to Verse 2";
                  thumbnailName = "lyrics-spells.png";
                  categoryCode = "composing-arranging-tools";
            }
      }

      function exitPlugin() {
            (typeof(quit) === 'undefined' ? Qt.quit : quit)();
      }

      // True if any chord in the range (any staff/voice) carries a target-verse lyric.
      function hasTargetVerse(topStaff, bottomStaff, endTick) {
            for (var staff = topStaff; staff <= bottomStaff; staff++) {
                  for (var v = 0; v < 4; v++) {
                        var c = curScore.newCursor();
                        c.rewind(1); // SELECTION_START
                        c.staffIdx = staff;
                        c.voice = v;
                        while (c.segment && c.tick < endTick) {
                              if (c.element && c.element.type === Element.CHORD) {
                                    var ly = c.element.lyrics;
                                    for (var i = 0; i < ly.length; i++) {
                                          if (ly[i].verse === targetVerse) return true;
                                    }
                              }
                              c.next();
                        }
                  }
            }
            return false;
      }

      function reduceStaffVoice(staff, voice, endTick) {
            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            c.staffIdx = staff;
            c.voice = voice;
            while (c.segment && c.tick < endTick) {
                  if (c.element && c.element.type === Element.CHORD) {
                        var chord = c.element;
                        // Remove every lyric that isn't on the target verse.
                        for (var j = chord.lyrics.length - 1; j >= 0; j--) {
                              if (chord.lyrics[j].verse !== targetVerse) {
                                    chord.remove(chord.lyrics[j]);
                              }
                        }
                        // Renumber whatever remains down to verse 1 (index 0).
                        for (var m = 0; m < chord.lyrics.length; m++) {
                              chord.lyrics[m].verse = 0;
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

            // Safety: with no target-verse lyrics in the selection, do nothing
            // rather than deleting every other verse.
            if (!hasTargetVerse(topStaff, bottomStaff, endTick)) { exitPlugin(); return; }

            curScore.startCmd();
            for (var staff = topStaff; staff <= bottomStaff; staff++) {
                  for (var v = 0; v < 4; v++) {
                        reduceStaffVoice(staff, v, endTick);
                  }
            }
            curScore.endCmd();

            exitPlugin();
      }
}
