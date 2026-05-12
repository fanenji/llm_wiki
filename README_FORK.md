# Fork — `dark-mode-fork`

Fork di [nashsu/llm_wiki](https://github.com/nashsu/llm_wiki) con un set ridotto di modifiche pensate per essere facili da mantenere allineate con upstream.

## Modifiche introdotte

### 1. Dark mode automatica in base alle preferenze del SO
**File:** `src/main.tsx` (4 righe aggiunte)

Applica la classe `dark` su `<html>` quando il sistema operativo è in dark mode (`prefers-color-scheme: dark`) e si aggiorna in tempo reale se l'utente cambia tema OS mentre l'app è aperta. La codebase aveva già la palette `.dark` completa in `src/index.css` e le varianti `dark:` di Tailwind nei componenti — mancava solo l'innesco.

### 2. Etichette del grafo reattive al tema
**File:** `src/components/graph/graph-view.tsx` (3 modifiche puntuali)

Il grafo sigma.js disegna le label su canvas, quindi le varianti `dark:` di Tailwind non lo toccano. È stato aggiunto un observer sulla classe `dark` di `<html>` che forza il remount del SigmaContainer con `labelColor` chiaro quando il tema cambia.

### 3. Estensione browser compatibile con Firefox/Zen
**File:** `extension/manifest.json` (aggiunta chiave `browser_specific_settings`)

Aggiunto il blocco `gecko` necessario perché Firefox (e browser basati su Firefox come Zen) riconosca correttamente l'estensione durante l'installazione manuale. L'estensione originale era Chrome-only; l'API `chrome.*` è supportata come alias in Firefox senza modifiche al codice.

### 4. CLAUDE.md
**File:** `CLAUDE.md`

Guida per le sessioni di Claude Code (architettura, comandi, convenzioni). Pura documentazione fork-only.

## Esecuzione

### Prerequisiti

- **Node.js** ≥ 18 (testato su Node 25)
- **Rust + Cargo** — Tauri compila un backend Rust nativo:
  ```bash
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
  source "$HOME/.cargo/env"
  ```

### Installazione dipendenze

```bash
npm install
```

### Sviluppo

```bash
npm run tauri dev
```

Avvia il dev server Vite su `http://localhost:1420` **e** lancia una finestra nativa Tauri. **Usa la finestra nativa**, non la tab del browser: il ponte IPC di Tauri (`window.__TAURI_INTERNALS__`) viene iniettato solo nella webview nativa, quindi creare/aprire progetti dal browser fallisce con `TypeError: window.__TAURI_INTERNALS__ is undefined`.

La prima compilazione del backend Rust richiede 5–10 minuti; le successive sono incrementali.

Se la porta 19827 risulta occupata (clip server per la Chrome extension), c'è probabilmente un'istanza precedente ancora viva:

```bash
lsof -ti:19827 | xargs kill -9
```

### Build di produzione

```bash
npm run tauri build
```

Genera gli installer nativi (`.dmg`, `.msi`, `.deb`, `.AppImage` a seconda della piattaforma) in `src-tauri/target/release/bundle/`.

## Estensione browser

L'estensione in `extension/` permette di clippare pagine web direttamente nel wiki. Il clip server gira sulla porta 19827 (avviato automaticamente con `npm run tauri dev`).

### Chrome

1. Apri `chrome://extensions`
2. Attiva **Developer mode**
3. **Load unpacked** → seleziona la cartella `extension/`

### Firefox / Zen

Firefox richiede estensioni firmate da Mozilla per l'installazione permanente. Per bypassarlo:

1. Apri `about:config` e imposta `xpinstall.signatures.required` → `false`
2. Genera il pacchetto `.xpi`:
   ```bash
   ./extension/build-xpi.sh
   ```
3. Apri `about:addons` → ingranaggio → **"Install Add-on From File..."** → seleziona `extension/llm-wiki-clipper.xpi`

> Il `.xpi` va ricreato solo quando modifichi i file in `extension/`, **non** quando ricompili il backend Rust.

## Manutenzione rispetto a upstream

```bash
# setup una tantum
git remote add upstream https://github.com/nashsu/llm_wiki.git

# allineamento periodico
git checkout main
git pull upstream main
git push origin main
git checkout dark-mode-fork
git rebase main
```

Eventuali conflitti saranno circoscritti ai file elencati sopra.
