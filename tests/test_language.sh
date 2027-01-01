#!/usr/bin/env bash
# The software is English only: fails if Italian comes back into any tracked text file. Usage: tests/test_language.sh
# The translations (localization/) are checked by tests/test_locale.gd. Three other exceptions: this file, an option of the engine (mobile_vr), and the README line that names the external AssetPipeline sound groups.
cd "$(dirname "$0")/.."
WORDS='il|gli|della|delle|degli|dello|nella|nelle|sulla|dalla|dalle|alla|alle|che|chi|sono|anche|quando|perche|senza|questo|questa|ogni|dopo|prima|sempre|mobile|mobili|porta|porte|arma|armi|zombi|mondo|muro|muri|stanza|piano|piani|carta|carte|gioco|giocatore|giocatori|trappola|trappole|scrivania|colpo|colpi|vita|salute|danno|danni|velocita|partita|uscita|assedio|circolare|obiettivo|prova|foglio|foto|esito|risultato|avvio|fallito|diverso|modalita|sviluppatore|personaggio|personaggi|impiegato|contabile|direttrice|amministratore|guardia|catalogo|salvataggio|uso'
FILES=$(git ls-files -co --exclude-standard | grep -vE '\.(glb|res|scn|png|jpg|wav|ogg|bin|uid|import|ttf|ogv)$' | grep -vE '^(tests/test_language.sh|localization/strings.csv|localization/glossary.md)$')
BAD=$( { echo "$FILES" | tr '\n' '\0' | xargs -0 grep -nHE '[àèéìòùÀÈÉÌÒÙ]'
  echo "$FILES" | tr '\n' '\0' | xargs -0 perl -ne 'while (/(?<![A-Za-z0-9])('"$WORDS"')(?![A-Za-z])/gi) { print "$ARGV:$.:$_"; last } close ARGV if eof'
  git ls-files -co --exclude-standard | grep -v '^tests/test_language.sh$' | grep -iE "(^|[^a-z])($WORDS)([^a-z]|\$)"; } | grep -vE '^README.md:[0-9]+:.*packages/sfx/gc_|module_mobile_vr_enabled' | sort -u)
if [ -n "$BAD" ]; then echo "$BAD" | cut -c1-200 | head -40; echo 'FAIL Italian found'; echo 'RESULT: language failed'; exit 1; fi
echo 'ok   no Italian in the tracked files'; echo 'RESULT: language ok'
