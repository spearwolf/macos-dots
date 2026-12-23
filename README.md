# macos-dots

Dotfiles für macOS: [Ghostty](https://ghostty.org) als Terminal, darin tmux. Ghostty und tmux laufen beide mit Dracula-Farben; in den Tastenbelegungen sind beide aufeinander abgestimmt.

## Setup

### 1. Abhängigkeiten

```sh
brew install tmux
brew install --cask ghostty                        # falls Ghostty noch fehlt
brew install --cask font-jetbrains-mono-nerd-font
```

Ghostty bringt JetBrains Mono auch selbst mit. Die Nerd-Font-Variante stellt sicher, dass `font-family = "JetBrainsMono Nerd Font Mono"` die installierte Schrift findet. Prüfen mit:

```sh
ghostty +list-fonts --family="JetBrainsMono Nerd Font Mono"
```

### 2. Configs verlinken

Die Dateien bleiben im Repo, im System liegen nur Symlinks darauf. Aus dem Repo-Verzeichnis heraus ausführen (der Ablageort ist egal, `$PWD` liefert den absoluten Pfad):

```sh
ln -s "$PWD/tmux.conf" ~/.tmux.conf
mkdir -p ~/.config/ghostty
ln -s "$PWD/ghostty/config" ~/.config/ghostty/config
ln -s "$PWD/ghostty/shaders" ~/.config/ghostty/shaders
```

Der Link auf `shaders` ist nötig, weil Ghostty den relativen Pfad `custom-shader = shaders/…` gegen `~/.config/ghostty` auflöst, nicht gegen das Repo.

Liegt dort schon eine Datei, bricht `ln -s` ab. Die alte Datei dann vorher sichern oder entfernen.

Ghostty liest danach zusätzlich `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty`. Was dort steht, überschreibt das Repo, die Datei sollte also leer bleiben oder ganz fehlen.

### 3. Ghostty neu starten

Ghostty einmal ganz beenden (`cmd+q`) und neu starten. Beim Start fragt macOS nach der Bedienungshilfen-Freigabe. Die braucht die globale Taste `cmd+^`, die das Quick Terminal von oben einblendet. Ohne Freigabe tut die Taste nichts, eine Fehlermeldung gibt es nicht. Nachtragen lässt sich die Freigabe unter Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen.

### 4. Tab-Übersicht auf `cmd+shift+t`

macOS-Fenstertabs haben im Menü Window den Eintrag „Show All Tabs“, eine Übersicht aller Tabs. Eine Ghostty-Action dafür gibt es auf macOS nicht (`toggle_tab_overview` ist Linux-only), die Taste kommt deshalb über die App-Kurzbefehle des Systems:

```sh
defaults write com.mitchellh.ghostty NSUserKeyEquivalents -dict-add "Show All Tabs" '@$t'
```

Wirkt nach einem Neustart von Ghostty. In `ghostty/config` ist dafür der Ghostty-Default `cmd+shift+t=undo` per `unbind` freigegeben (Undo bleibt auf `cmd+z`). Der Menütitel muss exakt passen, Ghostty hat englische Menüs. Wieder entfernen: `defaults delete com.mitchellh.ghostty NSUserKeyEquivalents`.

### 5. Fensterrahmen: Regenbogen-Shader und JankyBorders

Das fokussierte Ghostty-Surface bekommt per `custom-shader` einen pulsierenden Regenbogen-Rahmen (`ghostty/shaders/rainbow-border.glsl`), mit wandernden hellen und dunklen Abschnitten und vereinzelten Flammen, die nach innen aufsteigen. Davor läuft `ghostty/shaders/rgb-glitch.glsl`: An vereinzelten, wandernden Stellen zerfällt der Text kurz in seine Farbkanäle. Zum Abschalten die betreffende `custom-shader`-Zeile auskommentieren. Ghostty rendert die Animation nur im fokussierten Surface. Die Tab-Titelleiste (`macos-titlebar-style = tabs`) zeichnet macOS selbst, der Rahmen beginnt deshalb darunter. Oben ist er gedimmt, damit Ghosttys blauer Fortschrittsbalken (OSC 9;4, Farbe nicht konfigurierbar) sichtbar bleibt. Nach Änderungen am Shader: `cmd+shift+,`. Kompiliert er nicht, ignoriert Ghostty ihn ohne Meldung.

Eine Animation über JankyBorders wurde verworfen: Das Programm kann nur feste Farben, Zwei-Farben-Verläufe und `glow`, und eine Update-Schleife mit 15 Aufrufen pro Sekunde kostete `borders` rund 37 % eines Kerns.

**Stand:** Der `borders`-Dienst ist gestoppt (`brew services stop felixkratz/formulae/borders`, seit 2026-12-23), weil Shader und JankyBorders zusammen einen Doppelrahmen ergeben. Formel und `bordersrc` bleiben als Rückfallebene; wieder einschalten mit `brew services start felixkratz/formulae/borders`. Die Anleitung unten gilt für diesen Fall.

Ghostty läuft ohne Fensterschatten (`macos-window-shadow = false`, sonst hat das Quick Terminal eine sichtbare Kante). Damit dunkle Fenster übereinander unterscheidbar bleiben, zieht [JankyBorders](https://github.com/FelixKratz/JankyBorders) einen Rahmen in abgedunkeltem Dracula-Lila um das aktive Ghostty-Fenster:

```sh
brew tap felixkratz/formulae
brew trust --formula felixkratz/formulae/borders   # brew lädt Formeln aus Fremd-Taps erst nach Freigabe
brew install felixkratz/formulae/borders
mkdir -p ~/.config/borders
ln -s "$PWD/borders/bordersrc" ~/.config/borders/bordersrc
brew services start felixkratz/formulae/borders     # startet auch bei jedem Login
```

Ohne Argumente gestartet, führt `borders` `~/.config/borders/bordersrc` aus. Nach Änderungen an der Datei: `brew services restart felixkratz/formulae/borders`, oder `borders width=6.0` für einen Live-Test (ein zweiter Aufruf aktualisiert den laufenden Prozess).

### 6. Beim Login starten

Die Config setzt `initial-window = false`: Ghostty startet ohne Fenster und wartet im Hintergrund auf `cmd+^`. Damit das schon ab dem Login gilt, Ghostty als Anmeldeobjekt eintragen. Am einfachsten per Rechtsklick aufs Dock-Icon → Optionen → Bei der Anmeldung öffnen. Der Eintrag erscheint dann unter Systemeinstellungen → Allgemein → Anmeldeobjekte.

Alternativ, etwa für ein Setup-Skript:

```sh
osascript -e 'tell application "System Events" to make login item at end with properties {path:"/Applications/Ghostty.app", hidden:true}'
```

`initial-window = false` gilt auch beim Start von Hand, etwa über Spotlight. Dann erscheint ebenfalls kein Fenster. Ein Klick aufs Dock-Icon oder `cmd+n` öffnet eins.

## Prüfen & neu laden

```sh
ghostty +validate-config --config-file=ghostty/config
tmux source-file ~/.tmux.conf
```

In Ghostty lädt `cmd+shift+,` die Config neu.
