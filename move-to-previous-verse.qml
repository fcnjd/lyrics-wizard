/*
 * SPDX-License-Identifier: GPL-3.0-only
 * MuseScore-Studio-CLA-applies
 *
 * Move to Previous Verse
 *
 * Headless, shortcut-driven companion plugin. Takes the currently selected
 * lyrics and moves them to the previous verse (decreases the verse number by
 * one), in a single undoable step. Designed for screen-reader users — no UI,
 * no dialogs; assign a shortcut in Preferences and trigger it.
 *
 * Select the lyrics you want to move first (e.g. select a range, optionally
 * narrowed to one verse with a "Select Verse N" plugin), then press your
 * shortcut. Lyrics already on verse 1 are left untouched (there is no earlier
 * verse to move them to).
 *
 * Caution: each syllable is moved individually. Moving a verse onto another
 * existing verse can scramble syllables. Proofread after moving.
 */

import QtQuick 2.2
import MuseScore 3.0

MuseScore {
      version:  "1.0"
      description: "Move the selected lyrics to the previous verse (verse number minus one)."
      menuPath: "Plugins.Move to Previous Verse" // Ignored in MuseScore 4

      // Parsed by MuseScore 4.4+ before the QML is loaded:
      //4.4 title: "Move to Previous Verse"
      //4.4 thumbnailName: "lyrics-spells.png"
      //4.4 categoryCode: "composing-arranging-tools"

      requiresScore: true

      // Fallback for MuseScore 4.0–4.3, which ignores the //4.4 comments:
      Component.onCompleted: {
            if (mscoreMajorVersion == 4 && mscoreMinorVersion <= 3) {
                  title = "Move to Previous Verse";
                  thumbnailName = "lyrics-spells.png";
                  categoryCode = "composing-arranging-tools";
            }
      }

      function exitPlugin() {
            (typeof(quit) === 'undefined' ? Qt.quit : quit)();
      }

      onRun: {
            if (!curScore) { exitPlugin(); return; }

            // Collect the selected lyrics, grouped by verse, before changing anything.
            var byVerse = [];
            var elems = curScore.selection.elements;
            for (var i in elems) {
                  var e = elems[i];
                  if (e.type == Element.LYRICS) {
                        if (!byVerse[e.verse]) byVerse[e.verse] = [];
                        byVerse[e.verse].push(e);
                  }
            }

            curScore.startCmd();
            // Ascending verse order: lower verses move first so they don't
            // collide with the ones above them.
            for (var v = 0; v < byVerse.length; v++) {
                  if (!byVerse[v]) continue;
                  if (v === 0) continue; // verse 1 has no previous verse
                  for (var j = 0; j < byVerse[v].length; j++) {
                        byVerse[v][j].verse -= 1;
                  }
            }
            curScore.endCmd();

            exitPlugin();
      }
}
