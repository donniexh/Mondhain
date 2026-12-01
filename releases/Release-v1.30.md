# Mondhain-Paket v1.30

Mondhain 0.54.0
(unverändert: How to Quest 0.7.0 · Multibox 0.5.1 · Greifzeit 1.20.0 · alle Gewänder)

## Gruppenfenster wie bei ElvUI
Die Gruppenfenster nutzen jetzt Blizzards **AuraContainer**, so wie ElvUI in Forever. Das Spiel sucht und aktualisiert die Auren selbst, auch im Kampf.
- **HoTs und Stärkungen:** Kleine farbige Kästchen an festen Plätzen zeigen sie an, nach der ElvUI-Forever-Liste und mit Restzeit-Uhr.
  - Druide: Verjüngung unten links, Nachwachsen unten rechts, Mal der Wildnis oben links, Dornen oben rechts, Anregen in der Mitte.
  - Paladin: Segen oben links, Auren unten links, Segen des Lichts unten rechts, Schutzsegen oben rechts, Freiheit und Opferung in der Mitte.
  - Die übrigen Klassen folgen der ElvUI-Liste.
  - Eigene HoTs erscheinen nur, wenn du sie gewirkt hast. Gruppen-Stärkungen erscheinen von allen.
- **Schwächungen:** bis zu 3 Symbole unten rechts, mit Uhr, Stapeln und farbigem Rand je Schwächungstyp.
- **Von dir bannbar:** farbiger Rahmen und Schleier über dem Lebensbalken.
- **Rückfall:** Ohne AuraContainer laufen die bisherigen Anzeigen weiter.

## Wächter
- **Freizaubern im Kampf:** wird jetzt angezeigt. Stärkungen werden zuerst über die Zauber-ID gesucht, und die funktioniert auch im Kampf.
