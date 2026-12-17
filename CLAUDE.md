# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Was das ist

Dotfiles für macOS, derzeit zwei Configs: `tmux.conf` und `ghostty/config`. Kein Build, kein Install-Skript, keine Tests. Kommentare in den Configs sind deutsch — neue Kommentare ebenso.

## Installation / Verlinkung

Setup-Schritte (Brew-Pakete, Font, Symlinks, Bedienungshilfen-Freigabe) stehen in `README.md` — bei Änderungen am Setup dort mitpflegen.

- `tmux.conf` ist per Symlink aktiv: `~/.tmux.conf -> <repo>/tmux.conf` (Repo-Ort je nach Mac verschieden, z. B. `~/spaceland/macos-dots` oder `~/local/macos-dots`). Änderungen wirken also direkt auf die laufende Umgebung.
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

- **Farben:** Ghostty nutzt `theme = Kanagawa Dragon`, aber mit `background = #000000`: Das füllt das Padding unter der tmux-Statuszeile schwarz, denn `window-padding-color = extend` setzt bei Powerline-Pfeilen in der Randzeile aus (`extend-always` zieht stattdessen jede Spalte samt abgeschnittener Pfeile nach unten — nicht wieder einführen). Die Panes malt tmux per `window-style`/`window-active-style bg=#181616` selbst im Kanagawa-Dunkelgrau; ohne tmux ist ein Ghostty-Fenster schwarz. tmux orientiert sich an Dracula: Statuszeile `#282a36`, Session-Segment `#bd93f9`, aktives Fenster `#44475a`, inaktive Fenster `#6272a4`, Prefix-Signal `#ff5555`. Pane-Trennlinien bewusst dezent (`#383a4a` inaktiv, `#6272a4` aktiv, beide auf `bg=#181616`) — ohne eigene `pane-border-style` nimmt tmux die helle Terminal-Vordergrundfarbe. Theme-Dateien liegen unter `/Applications/Ghostty.app/Contents/Resources/ghostty/themes/` (`Kanagawa Dragon`, `Dracula`).
- **Cursor:** Ghostty setzt Block + Blink; tmux reicht DECSCUSR per `terminal-overrides` (`Ss`/`Se`) an Ghostty durch.
- **Scroll-Keybinds:** tmux bindet `C-S-Up/Down/PPage/NPage/Home/End` (ohne Prefix) zum Scrollen der Pane-History. Damit die Tasten tmux erreichen, darf Ghostty sie nicht selbst konsumieren — deshalb die expliziten `ctrl+shift+{up,down,page_up,page_down,home,end}=unbind` nach dem Keybind-Block. Neue Ghostty-Keybinds auf `ctrl+shift+…` gegen diese tmux-Bindings prüfen.
- **Tastatur:** tmux `extended-keys` (CSI u) und `terminal-features` greifen über das Muster `xterm*` — passt, solange Ghostty `term = xterm-ghostty` behält.
- **Scrollback:** Ghostty `scrollback-limit-bytes = 10000000`, tmux `history-limit 100000` (Zeilen).
