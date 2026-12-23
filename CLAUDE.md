# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Was das ist

Dotfiles für macOS, derzeit drei Configs: `tmux.conf`, `ghostty/config` und `borders/bordersrc` (JankyBorders). Kein Build, kein Install-Skript, keine Tests. Kommentare in den Configs sind deutsch — neue Kommentare ebenso.

## Installation / Verlinkung

Setup-Schritte (Brew-Pakete, Font, Symlinks, Bedienungshilfen-Freigabe) stehen in `README.md` — bei Änderungen am Setup dort mitpflegen.

- `tmux.conf` ist per Symlink aktiv: `~/.tmux.conf -> <repo>/tmux.conf` (Repo-Ort je nach Mac verschieden, z. B. `~/spaceland/macos-dots` oder `~/local/macos-dots`). Änderungen wirken also direkt auf die laufende Umgebung.
- `borders/bordersrc` ebenso: `~/.config/borders/bordersrc -> <repo>/borders/bordersrc`, ausführbares Shell-Skript, läuft über `brew services` (`felixkratz/formulae/borders`) — **seit 2026-12-23 gestoppt**, der Regenbogen-Shader ersetzt den Rahmen. Neu laden: `brew services restart felixkratz/formulae/borders`.
- `ghostty/shaders/` ebenso: `~/.config/ghostty/shaders -> <repo>/ghostty/shaders` (Ghostty löst `custom-shader = shaders/…` relativ zu `~/.config/ghostty` auf, nicht zum Repo).
- `ghostty/config` ebenso: `~/.config/ghostty/config -> <repo>/ghostty/config`. Ghostty lädt danach noch `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` (leer) — was dort landet, überschreibt das Repo.

## Prüfen & Neu laden

```sh
ghostty +validate-config --config-file=ghostty/config   # Exit 0 = gültig
ghostty +show-config --default --docs                    # alle Optionen mit Doku
tmux source-file ~/.tmux.conf                            # tmux-Config live neu laden
```

In Ghostty lädt `cmd+shift+comma` die Config neu; `ghostty +show-config` zeigt die tatsächlich wirksame Konfiguration.

## Aufbau von `ghostty/config`

Die Datei (~3600 Zeilen, Stand Ghostty 1.4) ist ein vollständig ausgeschriebenes Ghostty-Template: jede Option steht mit ihrem Doku-Kommentar da. Nicht gesetzte Optionen stehen mit ihrem Default auskommentiert direkt darunter (`# key = default`); zum Setzen das `# ` entfernen und den Wert ändern. Keine leeren aktiven Zeilen wie `selection-foreground =` stehen lassen — ein leerer Wert setzt die Option auf den eingebauten Default zurück und überschreibt damit, was `theme` gesetzt hat. Gesetzte Werte findet man mit:

```sh
grep -nEv '^\s*(#|$)' ghostty/config
```

Eine Option an ihrer bestehenden Stelle ändern, nicht unten anhängen — sonst existiert sie doppelt, und der spätere Wert gewinnt stillschweigend. Ausnahme ist bewusstes Überschreiben wie bei den `unbind`-Zeilen nach dem Keybind-Block.

Das Template wurde mit Ghostty 1.4 aus `ghostty +show-config --default --docs` neu erzeugt. Dabei weggelassen: GTK-/X11-/FreeType-/cgroup- und sonstige Linux-only-Optionen sowie die Default-Dumps von `keybind`, `palette` und `command-palette-entry` (Doku steht da, Werte nicht). `quick-terminal-size` fehlt im Doku-Dump (leerer Default) und ist von Hand eingefügt. Bei künftigen Ghostty-Updates genauso vorgehen und die gesetzten Werte samt deutscher Kommentare übertragen; danach `ghostty +show-config` vorher/nachher vergleichen. Nicht wieder einführen: Ghostty-Keybinds addieren sich zu den macOS-Defaults (cmd-basiert), jeder zusätzliche `ctrl+…`-Bind fängt Tasten ab, bevor tmux sie sieht. `command`/`initial-command` bleiben leer, damit die Login-Shell (`/opt/homebrew/bin/bash`) startet — `/bin/bash` wäre auf macOS Bash 3.2.

`macos-option-as-alt = left` ist bewusst nur links: deutsches Mac-Layout, die rechte Option-Taste wird für `@ ~ | [ ] { }` gebraucht.

## Kopplung zwischen Ghostty und tmux

Die beiden Configs sind aufeinander abgestimmt; wer eine ändert, muss die andere mitdenken:

- **Farben:** Beide Seiten nutzen Dracula. Ghostty mit `theme = Dracula`, aber `background = #1e1f29` — Draculas `#282a36` war zu grell. Unter der tmux-Statuszeile (`#282a36`) bleibt dadurch ein schmaler Padding-Streifen in der Ghostty-Hintergrundfarbe, weil `window-padding-color = extend` bei Powerline-Pfeilen in der Randzeile aussetzt — bewusst akzeptiert. Verworfen: `extend-always` (zieht jede Spalte samt abgeschnittener Pfeile nach unten) und ein abweichender Ghostty-`background` mit `window-style` in tmux (färbt jedes Ghostty-Fenster ohne tmux mit um). Vorher liefen Kanagawa Dragon mit `background = #101118` — zu kontrastreich; `#1e1f29` liegt dazwischen. tmux orientiert sich an Dracula: Statuszeile `#282a36`, Session-Segment `#bd93f9`, aktives Fenster `#44475a`, inaktive Fenster `#6272a4`, Prefix-Signal `#ff5555`. Pane-Trennlinien bewusst dezent (`#44475a` inaktiv, `#6272a4` aktiv) — ohne eigene `pane-border-style` nimmt tmux die helle Terminal-Vordergrundfarbe. Cursor in Dracula-Pink `#ff79c6`. Theme-Dateien liegen unter `/Applications/Ghostty.app/Contents/Resources/ghostty/themes/` (`Dracula`).
- **Fensterrahmen:** Ghostty hat `macos-window-shadow = false` (wegen der Quick-Terminal-Kante) und `background-opacity = 0.9` mit `background-blur = 40`; Fenster übereinander wären dadurch kaum zu trennen. JankyBorders rahmt deshalb nur Ghostty (`whitelist="ghostty"` — der Prozessname, mit `"Ghostty"` erscheint kein Rahmen) und nur das aktive Fenster in `#8e6ebb` (Dracula-Lila `#bd93f9` um 25 % abgedunkelt; inaktiv transparent), 3 pt breit. Einen eigenen Fensterrahmen kann Ghostty nicht zeichnen.
- **Regenbogen-Shader:** `custom-shader = shaders/rainbow-border.glsl` zeichnet im fokussierten Surface einen drehenden, pulsierenden Regenbogen-Rahmen (unfokussiert: nichts). Farbton und Puls-Phase sind per eigenem fbm-Feld (`HUE_*`, `PULSE_PHASE`) lokal verschoben, nichts läuft im Gleichtakt. Leuchtkraft per großflächigem fbm-Rauschen ungleichmäßig (`LUMA_MIN` 0.12 … `LUMA_MAX` 0.72). Vom Rand steigen Flammen nach innen auf: 3D-Noise in Randkoordinaten (entlang des Rands als Kreis, damit es keine Naht gibt; nach innen scrollend mit `FLAME_RISE_PX`). Eine dünn besetzte Hüllkurve (`FLAME_SPARSE`) lässt nur vereinzelt große Flammen bis `FLAME_PX` = 32 px zu, sonst bleibt ein Saum von 3 px. Damit nichts an festen Stellen steht, wandern die Flammenfelder mit `FLAME_DRIFT_PX` (24 px/s) um das Fenster; die feinen Zungen fahren mit ihrem Feld mit und bewegen sich darin nur relativ (`FLAME_WANDER_PX` 12 px/s, Pendeln ±`FLAME_SWAY_PX`). Getrennt, weil fürs Auge die Relativgeschwindigkeit zählt: gegenläufig addiert sie sich und wirkt hektisch. Pixel jenseits der Randzone steigen früh aus. Kompilierfehler meldet Ghostty nicht; geprüft wurde per WebGL2-Nachbau (Shadertoy-Prefix, `fragCoord.y` von oben) in Playwright. Ghostty liefert `fragCoord.y` von oben nach unten, nicht wie Shadertoy von unten — der Shader dreht die Achse deshalb selbst um (`p.y = -p.y`). Eckenradien getrennt: oben 0 px (eckig: darüber liegt die Tab-Titelleiste, das Fenster ist dort nicht rund), unten 38 px (Fensterecke von macOS 27, im Screenshot ca. 36 px gemessen). Oben auf 3 % gedimmt (`TOP_DIM`; 15 % war noch zu nah an der Farbe des Fortschrittsbalkens), mit langem Übergang an den Seiten (`TOP_FADE_PX` = 960 px, gekappt auf die halbe Surface-Höhe, damit kleine Fenster/Splits unten hell bleiben), damit Ghosttys blauer OSC-9;4-Fortschrittsbalken nicht untergeht; dessen Farbe ist nicht konfigurierbar (`progress-style` kennt nur `true`/`false`). Zusammen mit `macos-titlebar-style = tabs`; `hidden` würde den Rahmen rundum zeigen, nimmt aber das Ziehen über die Titelleiste weg (verworfen). Der Shader liegt *im* Fenster (~1,5 pt); `window-padding-x = 8` / `window-padding-y = 4` halten den Text davon frei. JankyBorders und Shader zusammen ergeben einen Doppelrahmen, deshalb ist der `borders`-Dienst gestoppt.
- **RGB-Glitch (`shaders/rgb-glitch.glsl`):** zweiter `custom-shader`, steht in der Config *vor* dem Rahmen, damit der Rahmen nicht mitglitcht (Ghostty führt die Shader in Config-Reihenfolge aus). Eine Maske aus 3D-Noise (`MASK_*`, zwei Oktaven) wählt im Schnitt ~5 % der Fläche, Flecken kommen und gehen; außerhalb steigt jedes Pixel nach einem Noise-Aufruf aus. Im Fleck klassische Kanaltrennung (`SPLIT = true`): Rot und Blau werden gegenläufig versetzt gelesen, Grün bleibt. Versatz aus feinkörnigem Noise (`WARP_PX` 70), vorwiegend horizontal (`AMP_Y` 0.3), bis `AMP_PX` = 10 px (Value Noise erreicht davon meist 30–60 %). `SPLIT = false` legt stattdessen nur Farbsäume per `max()` über das stehende Bild. Debug: `DEBUG_MASK = true` färbt die betroffenen Bereiche grün. Entstanden aus einem Wobble-Experiment (Displacement des ganzen Texts), das verworfen wurde.
- **Cursor:** Ghostty setzt Block + Blink; tmux reicht DECSCUSR per `terminal-overrides` (`Ss`/`Se`) an Ghostty durch.
- **Scroll-Keybinds:** tmux bindet `C-S-Up/Down/PPage/NPage/Home/End` (ohne Prefix) zum Scrollen der Pane-History. Damit die Tasten tmux erreichen, darf Ghostty sie nicht selbst konsumieren — deshalb die expliziten `ctrl+shift+{up,down,page_up,page_down,home,end}=unbind` nach dem Keybind-Block. Neue Ghostty-Keybinds auf `ctrl+shift+…` gegen diese tmux-Bindings prüfen.
- **Tastatur:** tmux `extended-keys` (CSI u) und `terminal-features` greifen über das Muster `xterm*` — passt, solange Ghostty `term = xterm-ghostty` behält.
- **Scrollback:** Ghostty `scrollback-limit-bytes = 10000000`, tmux `history-limit 100000` (Zeilen).
