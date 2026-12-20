# Lyrics Spells

A set of small, **headless** MuseScore Studio plugins for selecting and moving
lyrics between verses, splitting lyrics between staves, and extending a
syllable's melisma over the notes that continue it.  "Headless" means
each plugin has no window and no dialog — it does its work and exits
immediately.  That makes them usable with a screen reader and entirely
keyboard-driven: you assign a shortcut to each one and trigger it.

## Why headless?

These plugins exist because MuseScore 4 plugin windows are currently **not
screen-reader accessible** — a screen reader can't read the contents, and the
window doesn't even reliably take keyboard focus (see MuseScore issue
[#17474](https://github.com/musescore/MuseScore/issues/17474)).  That's a
limitation of MuseScore itself, not something a plugin can reliably work
around, so instead of a window these plugins do one well-defined thing each and
exit.

## Credits

These plugins are derived from the **Lyrics Wizard** plugin by Andy Lyttle
(Copyright © 2025, GPL-3.0).  Lyrics Wizard provides the same verse
selecting/moving operations through a window with checkboxes and buttons; this
project reimplements that functionality as headless, shortcut-driven plugins
for screen-reader users, and adds non-destructive lyric-splitting.  All files
remain under the GNU General Public License version 3 — see `LICENSE.md`.

## Installation

1. Download this repository (the green "&lt;&gt; Code" button → "Download Zip"),
   unzip it, and move the folder into your MuseScore Plugins folder.  This is
   normally in your Documents folder under `MuseScore4` (or `MuseScore3`).
2. In MuseScore, open **Plugins → Manage Plugins…** (or "Plugin Manager…").
   Enable each plugin you want to use by selecting it and clicking "Enable".
3. For each enabled plugin, open **Edit → Preferences → Shortcuts**, search for
   the plugin's name, double-click it, and assign a keyboard shortcut.

You must have a score open to use any of these plugins.

## The plugins

There is one plugin per action, because MuseScore assigns exactly one shortcut
per plugin and a headless plugin can't ask which action you want.

| Plugin | What it does |
|--------|--------------|
| `split-lyrics.qml` | Fill lyric-free matching chords from the nearest staff with lyrics, without changing existing lyrics. |
| `extend-lyrics.qml` | Grow a syllable's melisma over following lyric-free notes that continue it (per verse). |
| `move-to-previous-verse.qml` | Move the currently selected lyrics to the previous verse (verse number − 1). |
| `move-to-next-verse.qml` | Move the currently selected lyrics to the next verse (verse number + 1). |
| `select-verse-1.qml` … `select-verse-6.qml` | Narrow the current selection to only the lyrics of that one verse. |
| `reduce-to-verse-1.qml` … `reduce-to-verse-6.qml` | Within the selection, keep only that one verse, delete the rest, and renumber it to verse 1. |

Need more than six verses?  Copy `select-verse-6.qml` (or
`reduce-to-verse-6.qml`) to `…-7.qml`, change every "6" to "7" and set
`targetVerse: 6`, then enable it.

The plugins are designed to **combine**.  For example, to move only verse 2 to
the next verse: run "Select Verse 2" to narrow your range selection to verse 2,
then run "Move to Next Verse".  To delete verse 1: run "Select Verse 1", then
press Delete.

Every plugin runs silently and is a single Ctrl+Z away from being undone.

### Split Lyrics

Splits lyrics across matching empty chords in the selected staves, in a single
undoable step. At each rhythmic position, the plugin fills a chord only when it
has **no lyrics at all**. It copies every verse from the nearest selected staff
that has lyrics at that position, whether that staff is above or below. If a
lyric-bearing staff is equally near above and below, the one above is used.
Existing lyrics are never removed, changed, or supplemented. Verse number,
syllable joining (BEGIN/MIDDLE/END hyphenation), and melisma extender length
are preserved.

1. Make a range selection spanning at least two staves and the passage to fill.
2. Press the assigned **Split Lyrics** shortcut.

Lyrics are matched by rhythmic position, not pitch, so the command suits normal
choral writing. Rests and missing chords are ignored. If the selection covers
only one staff, has no eligible lyric source, or every matching chord already
has lyrics, the plugin silently makes no change. Your selection is preserved so
you can immediately navigate with the arrow keys to verify.

Notes covered by an existing lyric melisma or extender are also left empty: the
plugin reads lyric spans that began before or within the selection, so it does
not add a competing syllable to a continuation note. A visual slur by itself is
not lyric information in MuseScore; make sure sustained syllables are entered
as a lyric melisma/extender when you want them protected.

### Extend Lyrics

Marks lyric-free notes that continue the previous syllable as a **melisma**, in a
single undoable step. Within a range selection, every chord that has no lyrics
at all and begins exactly where the previous chord of the same staff and voice
ends gets the preceding syllable's extender line grown over it — separately for
each verse, so every verse row keeps its own melisma. A rest breaks the
continuation, existing lyrics are never changed or removed, and an extender that
already reaches far enough is left alone.

Why: MuseScore exports a melisma as `<extend/>` in the MusicXML, and converters
for singing-voice synthesizers (e.g. LibreSVIP → OpenUTAU) turn exactly that
into a `+~` note, meaning "the previous syllable continues here". A lyric-free
note *without* a melisma becomes the converter's default phoneme (`la`) instead,
so a held syllable comes out wrong — one per note that carries no lyric
information at all. This plugin is the one-press way to mark those notes.

1. Select the passage spanning the staves you want to fix (Ctrl+A selects the
   whole score).
2. Press the assigned **Extend Lyrics** shortcut.

Without a range selection the plugin processes the whole score, as Split Lyrics
does. Everything is one Ctrl+Z away.  (Tested with MuseScore Studio 4.7.8 on
Linux.)

### Move to Previous Verse / Move to Next Verse

Changes the verse number of the **currently selected** lyrics by one.
"Previous verse" means the verse number goes down by one (verse 2 → verse 1);
"next verse" means it goes up by one (verse 1 → verse 2).  Select the lyrics you
want to move first (a range selection works, optionally narrowed to one verse
with a "Select Verse N" plugin), then press the shortcut.  Lyrics already on
verse 1 cannot move to a previous verse and are left untouched.

As in the original Lyrics Wizard, each syllable is moved individually, so
moving a verse onto another existing verse can scramble things.  Proofread
after moving (and remember Ctrl+Z).

### Select Verse 1 … 6

Narrows your current selection down to only the lyrics of that one verse.  Make
a range selection that covers the lyrics (select the measures or the lyrics
themselves), then press the shortcut for the verse you want to keep.  If the
selection contains no lyrics of that verse, nothing changes.  This replaces the
checkbox + "Select & Close" workflow of the original windowed plugin.

### Reduce to Verse 1 … 6

Within your current range selection, this keeps only the chosen verse, deletes
all the other verses, and renumbers the kept verse down to verse 1 — in a
single undoable step.  Make a range selection that covers the passage (across
all staves you care about), then press the shortcut for the verse you want to
keep.

This is a one-press shortcut for the common "I want this passage to sing just
this one verse" operation, which otherwise takes a Select-Verse-then-delete
pass for every other verse plus several Move steps.  It's especially useful for
laying verses out sequentially for a singing-voice synthesizer (see the example
below).

As a safety measure, if the selection contains no lyrics on the chosen verse at
all, nothing is changed — so triggering the wrong shortcut by accident won't
wipe the other verses.  (Notes that simply have no syllable on that verse, e.g.
under a melisma, are left empty as expected.)

## Examples

### Deleting extra verses

Suppose a verse section repeats, and after copying and editing you've ended up
with both verse 1 and verse 2 lyrics sitting on top of each other in both
places.  You need to delete the verse 2 lyrics from where verse 1 should be,
and the verse 1 lyrics from where verse 2 should be.

1. Select the first passage (select the measures or the lyrics — either way it
   picks up both verses).  Run **Select Verse 2**, then press **Delete**.  Only
   the verse 2 lyrics are gone.
2. Select the second passage.  Run **Select Verse 1**, then press **Delete**.
   Now only the verse 2 lyrics remain there — but they should be verse 1.
   Select them (run **Select Verse 2** again on that passage) and run **Move to
   Previous Verse** to renumber them from 2 to 1.

### Inserting a new verse

Suppose your song has three verses and you want to insert a new verse 2, pushing
the old verses 2 and 3 down to 3 and 4.

1. Select the range covering the verses.
2. Run **Select Verse 3**, then **Move to Next Verse** (3 → 4).
3. Re-select the range, run **Select Verse 2**, then **Move to Next Verse**
   (2 → 3).  Always move the higher verse first so it doesn't collide with the
   one below it.
4. Verse 2 is now empty — enter your new lyrics there.

### Choral lyric line

You've entered the lyrics once on the soprano (top) staff of an SATB system and
want them under every voice.

1. Click the first note on the top staff, Shift-click the last note on the
   bottom staff to make a range selection spanning all four staves.
2. Run **Split Lyrics**. Empty matching chords on the alto, tenor, and bass
   staves are filled; lyrics already present anywhere remain unchanged.

### Laying verses out sequentially (e.g. for a singing-voice synthesizer)

A classic SATB setting writes the music once with all the verses stacked under
the notes, and the choir repeats the passage for each verse.  A singing-voice
synthesizer (and MuseScore's own playback) only sings the **first** verse line,
so to hear all the verses you need the music written out **linearly**, one copy
per verse, with the verse to be sung sitting in the verse 1 slot of each copy.

1. **(Not a plugin — plain MuseScore.)** Make the music linear: if the score
   uses repeats, run **Tools → Unroll Repeats**; otherwise copy the passage and
   paste it after itself until you have one copy per verse (five copies for five
   verses).  Each copy still carries all the stacked verses.
2. If a voice's notes don't all have words yet (e.g. some voices only had
   placeholder syllables), select a passage spanning all staves and run
   **Split Lyrics** so empty matching chords receive the full stacked lyrics.
   Then run **Extend Lyrics** on the same selection: the lower voices often
   have more notes than the melody, and a syllable held over them needs its
   melisma so that a singing-voice synthesizer hears a continuation instead of
   a fresh "la" syllable.
3. For each copy, select the whole passage across all staves, then press the
   **Reduce to Verse k** shortcut for the verse that copy should sing:
   - 1st copy → **Reduce to Verse 1**
   - 2nd copy → **Reduce to Verse 2**
   - … and so on.

   Each press leaves that copy with a single, sung verse 1 line containing the
   right verse's text.  Every press is a single Ctrl+Z away from being undone;
   proofread each passage with the screen reader afterwards, especially around
   hyphenated syllables and melismas.

## Version compatibility

These plugins are intended to work with both MuseScore 3.x and MuseScore 4.x on
Windows, Mac and Linux.  As with most plugins, they are likely to break in some
future version of MuseScore and need to be updated.
