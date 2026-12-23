# Web build

Use Godot 4.8 stable with its matching Web export templates and Node.js 24. From the project root, use a fresh output directory outside the project.

```sh
mkdir -p ../build
godot --headless --import
godot --headless --export-release Web ../build/index.html
node tools/play/pack.mjs ../build/index.pck ../build/fat.pck
python3 tools/play/slim.py ../build/fat.pck ../build/game.pck
node tools/play/split.mjs ../build/game.pck ../build/packs
node tools/play/build.mjs ../build ../web
node tools/play/test.mjs ../build ../web
node tools/play/fullscreen-test.mjs
node tools/play/shelf-test.mjs
node tools/play/host-test.mjs
godot --headless --fixed-fps 60 --script res://tests/studio.gd
godot --headless --fixed-fps 60 --script res://tests/dawn.gd
godot --headless --fixed-fps 60 --script res://tests/portable.gd
godot --headless --fixed-fps 60 --script res://tests/screens.gd
```

Serve the resulting web directory over HTTPS. Use the root URL.

## How it opens fast

Only the engine and a small first pack are needed before the title, about 15 MB. They start downloading as soon as the page is open, and the game wakes up behind the closed letter, so opening it is usually just a tap. While the title, the evening before sleep and the meadow are played, the other packs come in one after another. `data/packs.json` says what each pack holds, `split.mjs` cuts them, `play.js` fetches them and `src/realm/shelf.gd` takes them in. A place whose pack is still on its way waits behind the veil with a percentage, and that pack jumps the queue. Parts are named after their contents and kept in Cache Storage, so a second visit downloads nothing. With the browser's data saver on, packs are fetched only when they are needed.

When something new appears in the opening (before the village), add it to "start" in `data/packs.json`. A forgotten picture shows as an empty scrap until its pack arrives. `tests/packs.gd` checks the waiting.

## Details

 The opening page is the closed Katalan Studio letter (letter.webp, a picture of the game's own intro at 0.7 seconds). Inside the browser the intro starts at that same moment, so the page and the game join without a jump. Render it again if studio.gd changes. Nobody has to press anything: play.js shows the letter with a progress bar until the first packs are here and then uncovers the game. The first touch anywhere lets the browser play sound (`Hermanas.sounding`, the title tune waits for it) and fills the screen of a phone. The pack step targets the 4.8 v4 format, reuses source WebP bytes, keeps imported mip levels and removes art used only by earlier scenes, the painted effect sheets that the paper look never shows and WAV music that has a compressed twin. slim.py (needs Python with Pillow) recompresses mip copies and PNG drawings to high quality WebP and keeps the original wherever the difference would pass 38 dB for small copies or 42 dB for drawings. Together they take the pack from 154 MB to about 80 MB. Pictures outside art/realm and art/paper are kept when the code names them in full (`res://art/button.webp`), and the pack step stops if one is missing. The pack can be checked without the export templates: `godot --headless --export-pack Web ../build/index.pck`, run pack.mjs and slim.py, then `godot --main-pack ../build/game.pck`. To play with packs arriving late, copy them one at a time into a folder: `godot --main-pack ../build/packs/core.pck -- --packs=/some/folder:start,village,grove`. On an upright phone the opening page is turned by CSS and the game turns itself (`resize()` in game.gd). For link previews replace share.jpg in index.html with the full address of the site. The web shell requires WebGL 2 and DecompressionStream. IndexedDB stores local saves. The installed shortcut requires network access.

## A private claude.ai page

The same files run as a private claude.ai artifact. Where `window.claude.use` exists, play.js keeps the account backup in the reader's own shelf (`data/users/<id>/journey`), so the page must declare the capabilities `db`, `user` and `ui`. Leave out share.jpg and game.webmanifest there. At most 64 MiB can be sent in one call, so publish the .bin files in parts. `shelf-test.mjs` checks saving, reading, a conflict and failures.

## itch.io

Zip the contents of the web directory with index.html at the root of the ZIP (leave out share.jpg and game.webmanifest). Kind of project: HTML, "This file will be played in the browser", "Click to launch in fullscreen", Mobile Friendly. itch.io marks gzip parts with Content-Encoding, so the browser unpacks them before play.js. `host-test.mjs` checks both kinds of host.

## Optional account backup

Static builds provide file import and export. Only enable account backup behind a trusted site gateway which authenticates users, strips incoming identity headers and supplies the site-specific oai-authenticated-user-id. Keep this deployment owner-private.

Build with `node tools/play/build.mjs ../build ../site/dist/client --account`. Copy worker.mjs to dist/server/index.js as the Worker entry and 0000_journeys.sql to drizzle in the hosting project. Use the DB binding for D1, apply the migration and serve static assets from dist/client. The dynamic endpoint is /api/journey. The server takes the owner from the trusted gateway and conditionally writes one revision per account. A concurrent change returns HTTP 409. The client asks for confirmation before replacing an existing backup or importing to a local slot.

Verify a real WebGL 2 browser and a physical tablet before releasing broadly. Start a new journey, reload after a checkpoint, try a file export and import into a free slot, then test account transfer and interruption during battle. Check audio after the first interaction.
