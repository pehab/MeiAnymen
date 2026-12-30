# MeiAnymen und die Kraftkugeln

Kindgerechtes 2D-Rätselabenteuer. Im Werkhof trifft Anymen Seilfunke, sammelt den Haftfaden ein, zieht Öffnungshebel, schwingt über Dächer und bringt der Werkstatt drei Sicherungen.

## Spielen

Auf Android im Querformat mit den beiden Pfeilen laufen. Kraftkugeln schalten Fähigkeiten frei. Unten rechts die gewünschte Kraft antippen (Tastatur 1 bis 8 für Faden, Titan, Frost, Volt, Schatten, Aero, Aqua und Chronos), dann mit dem runden Aktionsknopf einsetzen. Nur die hell hinterlegte Kraft mit dem Pfeil ist aktiv. Die Auswahl bleibt bis zum Wechsel gespeichert. Am PC funktionieren Pfeiltasten oder A/D sowie Leertaste oder E. Die letzten sicheren Landepunkte werden lokal gespeichert.

## Android-Build

Godot 4.5.1, JDK 17 und Android-SDK 35. Godots Android-Exportvorlagen installieren, die SDK-Pfade in den Editoreinstellungen setzen und `python3 tools/prepare_android.py` ausführen. Die Android-Vorlage übernimmt den Installer für Updates. GitHub Actions importiert das Projekt, spielt das gesamte Abenteuer als Logiktest durch und kompiliert eine Test-APK.

### Release und Updates

- Die Paket-ID ist `de.pehab.meianymen`. Für jede neue Version den Namen in `project.godot` und `export_presets.cfg` aktualisieren und `version/code` erhöhen.
- Signierte Releases verwenden dauerhaft den Schlüssel, dessen Zertifikat in `android_plugin/certificate.sha256` festgehalten ist. Der private Schlüssel gehört in eine geschützte Sicherung. Das Repository enthält nur den öffentlichen Fingerabdruck.
- Das GitHub-Actions-Secret `MEIANYMEN_SIGNING` erwartet JSON mit `keystore` (der PKCS12-Datei als Base64) und `password`. Alias ist `meianymen`. Zum Veröffentlichen **Actions → Android → Run workflow → publish** auf `main` wählen. Der Workflow überprüft die Signatur vor der Veröffentlichung als `v<Version>` mit dem Asset `MeiAnymen.apk`.
- In der Android-App im Pausenmenü **Nach Update suchen** drücken. Die APK wird direkt von GitHub geladen. Android verlangt die Installationsbestätigung und gegebenenfalls einmalig die Erlaubnis für Installationen aus MeiAnymen. Die Paket-ID und das Signaturzertifikat bleiben gleich, damit der Spielstand beim Update erhalten bleibt.

## 0.2.0 · Titan und die Maschinenhalle

Nach der Werkstatt geht es mit den verbleibenden Herzen in die Halle. Die Aktionstaste bedient dort Ringe und verschiebt Kisten. Die Pfeile an den Kisten zeigen die Schieberichtung. Bei einem Fehler am Schaltpult kann man die Folge kostenlos wiederholen. Wer abstürzt oder unter die Presse gerät, verliert ein Herz. Nach dem letzten Herz beginnt ein neuer Versuch am Anfang der aktuellen Welt. Der beste erreichte Abschnitt bleibt auf dem Gerät gespeichert.

## 0.3.0 · Das Kraftwerk

Nach der Maschinenhalle warten Frost und Volt. Wer 0.2.1 schon geschafft hat, beginnt mit den verbliebenen Herzen am Kühlbecken. Die obere Lampenreihe zeigt das Ziel, die untere den aktuellen Zustand. Leuchtende Leitungen zeigen vor dem Drücken, welche Lampen sich ändern. Eine falsche Schaltung kostet kein Herz. Die nächste Etappe beginnt am Kontrollpunkt, innerhalb der Etappe lassen sich die Rätsel über das Pausenmenü zurücksetzen.

## 0.4.0 · Die Flucht

Nach dem Kraftwerk startet die Uhr mit dem ersten Schritt nach rechts. Der grüne Balken zeigt die Strecke, der gelbe die verbleibende Zeit. Am Abzweig fährt Volt eine sichere Brücke aus. Der Haftfaden führt bei Grün schneller ans Ziel. Ein Start bei Rot, ein Treffer, ein Absturz oder abgelaufene Zeit kosten je ein Herz. Wenn das letzte Tor zufällt, kann Volt es am Schalter erneut öffnen.

Gold gibt es bis 27 Sekunden, Silber bis 34 und Bronze bis 45. Das Pausenmenü hält die Uhr an. Nach dem Zieleinlauf lässt sich die Flucht mit den übrigen Herzen wiederholen. Die persönliche Bestzeit bleibt bei einem Neustart des Abenteuers erhalten. Abgeschlossene Spielstände aus 0.3.0 beginnen direkt vor der Flucht.

## 0.5.0 · Fabrik und geheimes Labor

Nach der Flucht führt „Weiter zur Fabrik“ in fünf neue Etappen ohne Zeitlimit. Schatten durchquert violette Wände. Aero treibt Windräder an und lässt Anymen über den Kanal gleiten. Auch ein zweiter Weg ist möglich. Achte auf verbundene Zeiger, die Punktmuster der Proben und die Pfeile des Wächters. Ein falscher Versuch beim Wächter setzt nur die laufende Runde zurück. Im Pausenmenü kannst du am letzten Kontrollpunkt neu ansetzen.

Die Universal-APK enthält komprimierte Godot-Bibliotheken für armeabi-v7a und arm64-v8a. Der Build prüft beide ELF-Architekturen und die Downloadgröße vor der Veröffentlichung. Android entpackt die benötigte Bibliothek bei der Installation.

[Weitere Entwicklung und Speedlevel](ROADMAP.md)

## 0.6.0 · Über den Wolken

Nach dem Labor führt „Weiter über die Wolken“ zum Luftschiff. Die Zeit läuft ab dem ersten Schritt nach rechts. Grüne Pfeile zeigen Rückenwind, rote Pfeile Gegenwind. Der kleine Balken zeigt, wie lange die Windrichtung noch gilt. Wer den beweglichen Haken bei Rot benutzt, verliert ein Herz. Die Eisbrücke ist die sichere Alternative. Ein abgelaufener Generator lässt sich erneut aufladen.

Für den Wolkenlauf gibt es Gold bis 24 Sekunden, Silber bis 31 und Bronze bis 45. Die Bestzeiten beider Rennen bleiben getrennt gespeichert. Wer den Wächter in 0.5.0 bereits besiegt hat, kann direkt vom Abschlussbildschirm aus weiterlaufen.

## 0.7.0 · Die schwebenden Gärten

Nach dem Wolkenlauf öffnet „Zu den schwebenden Gärten“ fünf ruhige Etappen. Mit den Pfeilen zu einer Station laufen, eine Kraft wählen und die Aktionstaste drücken. Bei den Becken mit dem Haftfaden erst die Quelle und dann das Ziel auswählen. Derselbe Ring hebt die Auswahl wieder auf. Goldene Marken zeigen die gewünschten Wasserstände und Zeigerrichtungen. Frost hält einzelne Räder oder Spiegel fest und löst sie wieder. Bei den Spiegeln zeigt der Lichtstrahl die Wirkung jeder Drehung.

Sobald die Blume blüht, nach rechts ins nächste Bild laufen. Die Gärten haben kein Zeitlimit. Fehler kosten kein Herz. „Ab Kontrollpunkt“ setzt das aktuelle Rätsel zurück. Spielstände aus 0.6.0 behalten ihre Rennzeiten und können direkt nach dem Wolkenlauf fortgesetzt werden.

## 0.8.0 · Weltkarte und versunkene Stadt

Im Pausenmenü „Weltkarte“ öffnen. Mit den Pfeilen laufen oder eine Station antippen. Die Aktionstaste startet eine freigeschaltete Welt mit drei Herzen und den bis dahin bekannten Kräften. Bei einem laufenden Versuch noch einmal bestätigen. Mit der Pausentaste zur bisherigen Partie zurückkehren. Die Karte behält Freischaltungen und Bestzeiten, es gibt einen aktiven Spielstand.

Nach den Gärten geht es direkt in die Stadt. Aqua wie jede Kraft von Hand auswählen. Die Aktionstaste wechselt in der Tauchschule und in den Korallengängen zwischen zwei Schwimmhöhen. Ohne Aqua bleiben unter Wasser zwölf Sekunden Luft. Im Pumpwerk vor dem Betreten des Wassers auf die Blitze achten. In der Rettungsstation reichen die Ladungen für drei Geräte. Titan kann die Auswahl links zurücksetzen.

Vor der Flutwelle beginnt die Zeit mit dem ersten Schritt. Der grüne Balken zeigt den Weg zum Boot, der blaue die Welle. Gold gibt es bis 24 Sekunden, Silber bis 30 und Bronze für jede spätere Rettung. Die Bestzeit bleibt gespeichert.

## 0.9.0 · Tempel der Zeit

Nach der Flutwelle öffnet sich die neunte Station auf der Weltkarte. Im Tempel die Kugel einsammeln, Chronos auswählen und die Aktionstaste drücken. Ein zweiter Druck löst einen zu früh gestoppten Lift oder ein Pendel wieder. Die goldenen Ringe zeigen, wo die Pendel anhalten sollen.

Der Haftfaden löst die Brücke und öffnet das Sandtor. Im Uhrwerk hält Chronos eine Uhr an. Überlege vor den beiden Volt-Impulsen, wo die freien Zeiger landen. Bei einem Fehlversuch spult Chronos die beiden Schritte zurück. „Ab Kontrollpunkt“ setzt das aktuelle Rätsel ohne Herzverlust zurück.

## 0.9.1 · Sterne und Geheimnisse

Jede der neun Stationen auf der Weltkarte bringt bis zu drei Sterne. Ein Stern gehört dir, wenn du die Welt schaffst. Für zwei darfst du in dieser Welt kein Herz verlieren. Für drei musst du im selben Lauf auch ihr Geheimnis finden. Ein Extraherz macht einen Verlust für die Wertung nicht rückgängig. Rätsel am Kontrollpunkt neu zu starten ist erlaubt.

Im Werkhof, in der Halle und in der Fabrik zählen die versteckten Herzen. In den anderen Welten gibt es je ein Sternensiegel. Geh nah heran, wähle die angezeigte Kraft und drücke die Aktionstaste. Die Siegel geben keine zusätzlichen Herzen.

Dein bestes Ergebnis bleibt auf der Weltkarte stehen. Tippe auf die Station und bestätige mit der Aktionstaste, um dich zu verbessern. Die Flutwelle allein zählt nur für die Zeit. Für Stadtsterne spielst du die ganze Stadt. Beim Update zählen bisher abgeschlossene Welten mit einem Stern. Für den laufenden alten Versuch ist kein früherer Herzverlust dokumentiert, daher sind weitere Sterne ab dem nächsten Weltstart möglich.

## 0.9.2 · Auf leisen Sohlen

Auf den Stegen der Maschinenhalle und des Kraftwerks sind drei Wachen unterwegs. Warte vor der ersten Bodenmarkierung, bis sich die Wache abwendet und der Pfeil erscheint. Der Ring zeigt die verbleibende Zeit. Laufe bis hinter die zweite Markierung. Wenn das Stoppsymbol schon wieder zu sehen ist, warte auf die nächste Gelegenheit.

Die Wachen lassen sich nicht angreifen.

## 0.9.3 · Ein Herz pro Entdeckung

Wer im Lichtkegel steht, verliert ein Herz und geht zurück in Deckung. Lass den Pfeil los und warte auf die nächste Gelegenheit. Gelöste Rätsel und die gewählte Kraft bleiben dabei erhalten. Für diesen Durchlauf ist noch ein Stern möglich. Sind alle Herzen weg, beginnt die aktuelle Welt von vorn.

## 1.0.0 · Die Festung des Kraftdiebs

Nach dem Tempel geht es mit den verbliebenen Herzen in die zehnte Welt. Über die Karte startet die Festung mit drei Herzen. Der Kraftdieb nimmt Anymen alle acht Kräfte ab. Gehe in der Torhalle zu einem hellen Tor und drücke die Aktionstaste. In jedem Paar ist die Reihenfolge frei. Löse Zahlenfolgen, stoppe Zeiger, sortiere Steine und schalte Lichtmuster. Ab dem zweiten Paar musst du die passende Kraft selbst auswählen. „Ab Kontrollpunkt“ führt zurück in die Torhalle.

Suche mit Schatten und Aqua die beiden Seitengänge. Hinter jeder Wache wartet einmal pro Lauf ein Extraherz. Für drei Sterne reicht ein gefundener Geheimgang mit Herz und ein Abschluss ohne Herzverlust.

Mit allen acht Kräften öffnet sich die Mitte der Halle. Löse die drei Schilde in der angezeigten Reihenfolge. Beim zweiten Schild geht es von rechts nach links. Ein Einsatz bei Rot oder mit der falschen Kraft kostet ein Herz. Geschaffte Schilde bleiben bis zum Ende des Versuchs erhalten.

Die Festungsflucht startet mit der ersten Bewegung. Du hast 45 Sekunden für acht Tore. Wähle die angezeigte Kraft und nutze sie im markierten Bereich. Bei Zeitüberschreitung verlierst du ein Herz und beginnst die Flucht erneut. Nach dem letzten Herz startet die ganze Festung von vorn. Die Bestzeit bleibt gespeichert. Insgesamt gibt es jetzt 50 Etappen und 30 Sterne.

## 1.1.0 · Level-Editor

Öffne über die Pause den **Level-Editor**. Mit den Pfeilen oben wechselst du zwischen sechs lokalen Speicherplätzen. Level 1 enthält ein spielbares Beispiel. Die anderen fünf starten mit Start und Ziel. Jede Änderung wird auf diesem Gerät getrennt vom Abenteuer gespeichert.

1. Wähle unten ein Bauteil und tippe auf ein Feld im Raster. Start und Ziel lassen sich so versetzen. Mehrere Felder können nacheinander gesetzt werden.
2. Wähle für eine Kugel oder Sperre eine der acht Kräfte. Lege die Kugel so, dass man sie vor der Sperre einsammeln kann.
3. Schalter öffnen alle Tore mit derselben Nummer. Es gibt drei unabhängige Schaltkreise. Eine Mauer versperrt den Weg dauerhaft.
4. Über **Test** prüfst du, ob das Ziel erreichbar ist. Tippe auf benachbarte Felder oder nutze die Pfeiltasten. Wähle eine eingesammelte Kraft unten oder mit 1 bis 8, bevor du auf ihre Sperre gehst. Es ist immer nur eine Kraft aktiv.
5. Betritt Laserfelder bei Grün. Bei Rot verlierst du ein Testherz. Mit **Neustart** beginnst du wieder mit drei Herzen. **Bauen** bringt dich zum unveränderten Entwurf zurück.

Der Radierer entfernt ein Feld. „Leeren“ fragt zur Sicherheit nach. „Rückgängig“ stellt auch eine geleerte Strecke wieder her, solange derselbe Speicherplatz geöffnet bleibt. Die eigenen Level bleiben lokal. Ab 1.2.0 lassen sich einzelne Kopien teilen.

## 1.2.0 · Level teilen

Beide Geräte brauchen mindestens Version 1.2.0. Öffnet im Pausenmenü den Level-Editor. Für den direkten Austausch verwendet ihr dasselbe private WLAN.

1. Auf dem empfangenden Tablet zuerst den gewünschten Speicherplatz wählen. Auf „Teilen“ und dann auf „↓ Empfangen“ tippen. Drei Kraftsymbole erscheinen.
2. Auf dem anderen Tablet das eigene Level öffnen und „Teilen“ und „↑ Senden“ wählen. Auf die Reihe mit den gleichen drei Bildern tippen.
3. Das empfangende Tablet zeigt eine Vorschau. „Test“ startet einen Versuch mit drei eigenen Herzen. „Vorschau“ bringt euch zum Entwurf zurück.
4. Zum Behalten „Speichern“ und „Ja, ersetzen“ drücken. „Verwerfen“ lässt den alten Bauplan unverändert. „Rückgängig“ stellt ihn nach dem Ersetzen wieder her, solange derselbe Platz offen ist.

Die Suche endet nach 90 Sekunden oder beim Verlassen der App. Die Bilder helfen bei der Zuordnung und sind kein Passwort. Die Gerätesuche verwendet IPv4-Broadcast im lokalen Netz. Erst nach der Auswahl geht der Bauplan direkt an das gewählte Gerät (UDP 45833 und 45834). Übertragen werden nur die 60 Spielfelder, keine Spielstände. Die Kopien lassen sich unabhängig weiterbauen.

Falls sich die Geräte nicht finden, etwa in einem isolierten Gast-WLAN, „Code kopieren“ wählen und den vollständigen Code als Text auf das zweite Gerät übertragen. Dort den Code kopieren und im Teilen-Menü „Code einfügen“ wählen. Auch hier prüft die App den Bauplan und zeigt zuerst die Vorschau.
