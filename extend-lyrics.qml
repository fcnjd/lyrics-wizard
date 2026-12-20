/*
 * SPDX-License-Identifier: GPL-3.0-only
 * MuseScore-Studio-CLA-applies
 *
 * Extend Lyrics
 *
 * Headless, shortcut-driven companion to Lyrics Wizard / Split Lyrics.
 * Within a range selection, every lyric-free chord that seamlessly continues
 * the preceding chord of the same staff+voice gets the preceding syllable's
 * melisma (MuseScore extender, stored as lyric.lyricTicks) extended over it -
 * per verse, so every verse row keeps its own extender.
 *
 * Why: MuseScore exports a melisma as <extend/> in the MusicXML lyric. LibreSVIP
 * turns exactly that into "+~" (OpenUTAU: vowel extension of the previous
 * syllable) and a lyric-free note without <extend/> into its default phoneme
 * "la". So a held syllable that is not marked as a melisma reaches OpenUTAU as
 * "la" instead of "+~".
 *
 * Existing lyrics are never changed or removed, only their extender length is
 * grown. Chords after a rest are left alone (a rest breaks the continuation).
 */
import QtQuick 2.2
import MuseScore 3.0

MuseScore {
      version: "1.0"
      description: "Extend a syllable's melisma over following lyric-free notes (per verse)."
      menuPath: "Plugins.Extend Lyrics" // Ignored in MuseScore 4

      // Parsed by MuseScore 4.4+ before the QML is loaded:
      //4.4 title: "Extend Lyrics"
      //4.4 thumbnailName: "lyrics-spells.png"
      //4.4 categoryCode: "composing-arranging-tools"

      requiresScore: true

      // Fallback for MuseScore 4.0-4.3, which ignores the //4.4 comments:
      Component.onCompleted: {
            if (mscoreMajorVersion == 4 && mscoreMinorVersion <= 3) {
                  title = "Extend Lyrics";
                  thumbnailName = "lyrics-spells.png";
                  categoryCode = "composing-arranging-tools";
            }
      }

      function exitPlugin() {
            (typeof(quit) === 'undefined' ? Qt.quit : quit)();
      }

      function gcd(a, b) {
            while (b > 0) {
                  var t = a % b;
                  a = b;
                  b = t;
            }
            return a;
      }

      // Melisma lengths are stored as a fraction of a whole note (1/4 = quarter).
      function melismaOf(lyric) {
            if (!lyric || !lyric.lyricTicks) {
                  return 0;
            }
            var num = lyric.lyricTicks.numerator;
            var den = lyric.lyricTicks.denominator;
            if (!den) {
                  return 0;
            }
            return 1920 * num / den;
      }

      function setMelisma(lyric, ticks) {
            var g = gcd(ticks, 1920);
            if (g <= 0) {
                  g = 1;
            }
            lyric.lyricTicks = fraction(ticks / g, 1920 / g);
      }

      function collectItems(cursor) {
            var items = [];
            var guard = 0;
            while (cursor.segment && guard < 50000) {
                  var el = cursor.element;
                  if (el && (el.type === Element.CHORD || el.type === Element.REST)) {
                        items.push({
                              tick: cursor.tick,
                              chord: (el.type === Element.CHORD ? el : null)
                        });
                  }
                  cursor.next();
                  guard++;
            }
            return items;
      }

      onRun: {
            if (!curScore) { exitPlugin(); return; }

            var c = curScore.newCursor();
            c.rewind(1); // SELECTION_START
            if (!c.segment) { exitPlugin(); return; } // no range selection
            var startTick = c.tick;
            var startStaff = c.staffIdx;

            c.rewind(2); // SELECTION_END
            // When the selection reaches the end of the score, rewind(2) leaves
            // cursor.tick === 0 - guard with lastSegment.tick + 1.
            var endTick = (c.tick === 0) ? curScore.lastSegment.tick + 1 : c.tick;
            var endStaff = c.staffIdx;
            var topStaff = Math.min(startStaff, endStaff);
            var bottomStaff = Math.max(startStaff, endStaff);

            if (endTick <= startTick) {
                  console.warn("ExtendLyrics| keine Bereichsauswahl - nichts getan");
                  exitPlugin();
                  return;
            }

            var jobs = [];        // {lyric, ticks} - apply order matters (largest last)
            var scanned = 0;
            var startedRuns = 0;

            for (var staff = topStaff; staff <= bottomStaff; staff++) {
                  for (var voice = 0; voice < 4; voice++) {
                        var cur = curScore.newCursor();
                        // Start at the score start so a continuation that begins
                        // before the selection is still recognised.
                        cur.rewind(0);
                        cur.staffIdx = staff;
                        cur.voice = voice;
                        var items = collectItems(cur);
                        if (items.length === 0) {
                              continue;
                        }
                        var runs = {}; // verse -> {lyric, ownerEnd, coveredEnd}
                        for (var i = 0; i < items.length; i++) {
                              var it = items[i];
                              var dur = (i + 1 < items.length) ? (items[i + 1].tick - it.tick) : 0;
                              if (!it.chord) {          // rest breaks every run
                                    runs = {};
                                    continue;
                              }
                              var lys = it.chord.lyrics;
                              if (lys.length > 0) {
                                    runs = {};
                                    for (var k = 0; k < lys.length; k++) {
                                          runs[lys[k].verse] = {
                                                lyric: lys[k],
                                                ownerEnd: it.tick + dur,
                                                coveredEnd: it.tick + dur
                                          };
                                    }
                                    scanned++;
                                    continue;
                              }
                              // lyric-free chord: does it continue a syllable?
                              var verses = [];
                              for (var v in runs) { verses.push(v); }
                              for (var n = 0; n < verses.length; n++) {
                                    var run = runs[verses[n]];
                                    if (it.tick !== run.coveredEnd) { // gap: not seamless
                                          delete runs[verses[n]];
                                          continue;
                                    }
                                    run.coveredEnd = it.tick + dur;
                                    if (it.tick >= startTick && it.tick < endTick) {
                                          var need = run.coveredEnd - run.ownerEnd;
                                          if (need > melismaOf(run.lyric)) {
                                                jobs.push({ lyric: run.lyric, ticks: need });
                                          }
                                    }
                              }
                        }
                  }
            }

            if (jobs.length === 0) {
                  console.warn("ExtendLyrics| fertig: keine Fortsetzung im Auswahlbereich (Textchords geprueft: " + scanned + ")");
                  exitPlugin();
                  return;
            }

            curScore.startCmd();
            for (var j = 0; j < jobs.length; j++) {
                  setMelisma(jobs[j].lyric, jobs[j].ticks);
            }
            curScore.endCmd();

            console.warn("ExtendLyrics| Melismen gesetzt: " + jobs.length
                         + " | Stimmen " + (topStaff + 1) + "-" + (bottomStaff + 1)
                         + " | Takte " + (startTick / 1920 + 1) + " bis " + (endTick / 1920 + 1));
            exitPlugin();
      }
}
