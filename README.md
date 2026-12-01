# Shatranj editable project
Open game/project.godot in Godot 4.7.2. All court meshes, textures, animation clips, lessons and game scripts are included. Use the matching official export templates. Main hosts the published GitHub Pages build.
```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/test_rules.gd
godot --headless --path game --script res://tests/test_capture_cinematics.gd
mkdir -p builds/web
godot --headless --path game --export-release Web ../builds/web/index.html
python3 prepare_web.py
python3 version_pages.py browser-site/github-pages
```
Serve browser-site/github-pages over HTTP for local play. The packaging script applies the compressed asset loader, web integrations, install manifest and offline cache.
