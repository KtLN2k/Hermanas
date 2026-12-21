# Web build

Use Godot 4.8 stable with its matching Web export templates and Node.js 24. From the project root, use a fresh output directory outside the project.

```sh
mkdir -p ../build
godot --headless --import
godot --headless --export-release Web ../build/index.html
node tools/play/pack.mjs ../build/index.pck ../build/game.pck
node tools/play/build.mjs ../build ../web
node tools/play/test.mjs ../build ../web
node tools/play/fullscreen-test.mjs
godot --headless --fixed-fps 60 --script res://tests/dawn.gd
godot --headless --fixed-fps 60 --script res://tests/portable.gd
```

Serve the resulting web directory over HTTPS. Use the root URL. The browser fetches the pack after the player presses the start button. The illustration is the original scene_title.webp. The pack step targets the 4.8 v4 format, reuses source WebP bytes, keeps imported mip levels and removes art used only by earlier scenes. Verify the allowlist when adding art outside art/realm. The web shell requires WebGL 2 and DecompressionStream. IndexedDB stores local saves. The installed shortcut requires network access.

## Optional account backup

Static builds provide file import and export. Only enable account backup behind a trusted site gateway which authenticates users, strips incoming identity headers and supplies the site-specific oai-authenticated-user-id. Keep this deployment owner-private.

Build with `node tools/play/build.mjs ../build ../site/dist/client --account`. Copy worker.mjs to dist/server/index.js as the Worker entry and 0000_journeys.sql to drizzle in the hosting project. Use the DB binding for D1, apply the migration and serve static assets from dist/client. The dynamic endpoint is /api/journey. The server takes the owner from the trusted gateway and conditionally writes one revision per account. A concurrent change returns HTTP 409. The client asks for confirmation before replacing an existing backup or importing to a local slot.

Verify a real WebGL 2 browser and a physical tablet before releasing broadly. Start a new journey, reload after a checkpoint, try a file export and import into a free slot, then test account transfer and interruption during battle. Check audio after the first interaction.
