/*
 * SPDX-License-Identifier: GPL-3.0-only
 * MuseScore-Studio-CLA-applies
 *
 * Select Verse 6
 *
 * Headless, shortcut-driven companion to Lyrics Wizard. Narrows the current
 * selection down to only the verse 6 lyrics within it, in a single undoable
 * step. Designed for screen-reader users — no UI, no dialogs; assign a
 * shortcut in Preferences and trigger it.
 *
 * Make a range selection that covers the lyrics (select the measures or the
 * lyrics themselves), then press your shortcut. Only the verse 6 lyrics in
 * that range stay selected; you can then delete them, move them with a
 * "Move Verse Up/Down" plugin, or navigate them with a screen reader.
 *
 * If the selection contains no verse 6 lyrics, nothing changes.
 */

import QtQuick 2.2
import MuseScore 3.0

MuseScore {
      version:  "1.0"
      description: "Narrow the selection to only the verse 6 lyrics within it."
      menuPath: "Plugins.Select Verse 6" // Ignored in MuseScore 4

      // Parsed by MuseScore 4.4+ before the QML is loaded:
      //4.4 title: "Select Verse 6"
      //4.4 thumbnailName: "lyrics-spells.png"
      //4.4 categoryCode: "composing-arranging-tools"

      requiresScore: true

      // The verse to keep, 0-indexed internally (verse 6 is stored as 5).
      property int targetVerse: 5

      // Fallback for MuseScore 4.0–4.3, which ignores the //4.4 comments:
      Component.onCompleted: {
            if (mscoreMajorVersion == 4 && mscoreMinorVersion <= 3) {
                  title = "Select Verse 6";
                  thumbnailName = "lyrics-spells.png";
                  categoryCode = "composing-arranging-tools";
            }
      }

      function exitPlugin() {
            (typeof(quit) === 'undefined' ? Qt.quit : quit)();
      }

      onRun: {
            if (!curScore) { exitPlugin(); return; }

            // Collect the matching lyrics BEFORE clearing the selection, since
            // clearing the selection changes curScore.selection.elements.
            var keep = [];
            var elems = curScore.selection.elements;
            for (var i in elems) {
                  var e = elems[i];
                  if (e.type == Element.LYRICS && e.verse == targetVerse) {
                        keep.push(e);
                  }
            }

            // Nothing to keep: leave the user's selection untouched.
            if (keep.length === 0) { exitPlugin(); return; }

            curScore.startCmd();
            curScore.selection.clear();
            for (var k = 0; k < keep.length; k++) {
                  curScore.selection.select(keep[k], true);
            }
            curScore.endCmd();

            exitPlugin();
      }
}
