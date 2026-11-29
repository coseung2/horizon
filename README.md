# Horizon (working title)

A city-building game on a living continent, made with Godot 4.6 and Blender, shipped for the web.

- `game/` — Godot project (GL Compatibility renderer, threaded web export)
- `native/` — C++ GDExtension for heavy simulation (traffic, economy) — coming in stage 4
- `art/` — Blender sources (Git LFS)
- `tools/` — build helpers (`serve-web.py` serves the web build with COOP/COEP headers)
- `docs/design.md` — design notes and roadmap

## Build and run (web)

```powershell
godot --headless --path game --import
godot --headless --path game --export-release Web ../build/web/index.html
python tools/serve-web.py 8060
```

Then open http://127.0.0.1:8060/.
