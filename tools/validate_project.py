#!/usr/bin/env python3
"""Static validator for Bramble & Pip Godot 4.3 project structure, scenes, icons, and GDScript files."""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REQUIRED_FILES = [
    "project.godot",
    "export_presets.cfg",
    "assets/icons/icon_512.png",
    "assets/icons/icon_foreground.png",
    "assets/icons/icon_background.png",
    "assets/icons/splash_logo.png",
    "scenes/main/main_menu.tscn",
    "scenes/game/world_scene.tscn",
    "scenes/tests/gameplay_test.tscn",
    "scripts/autoload/game_state.gd",
    "scripts/autoload/audio_manager.gd",
    "scripts/autoload/dialogue_data.gd",
    "scripts/player/bramble_mesh.gd",
    "scripts/player/bramble_controller.gd",
    "scripts/player/orbit_camera.gd",
    "scripts/world/world_builder.gd",
    "scripts/world/texture_factory.gd",
    "scripts/world/npc_meshes.gd",
    "scripts/world/collectibles.gd",
    "scripts/world/entities.gd",
    "scripts/world/projectile.gd",
    "scripts/world/boss_vexa.gd",
    "scripts/ui/hud.gd",
    "scripts/ui/ui_style.gd",
    "scripts/ui/touch_controls.gd",
    "scripts/ui/dialogue_box.gd",
    "scripts/ui/quiz_overlay.gd",
    "scripts/ui/pause_overlay.gd",
    "scripts/ui/settings_overlay.gd",
    "scripts/ui/main_menu.gd",
    "scripts/game/world_scene.gd",
    "scripts/tests/gameplay_test.gd",
]


def main() -> int:
    errors = []
    for rel in REQUIRED_FILES:
        full = os.path.join(ROOT, rel)
        if not os.path.isfile(full) or os.path.getsize(full) == 0:
            errors.append(f"Missing or empty file: {rel}")

    # Verify all res:// references in .godot / .cfg / .tscn / .gd exist
    ref_re = re.compile(r'res://([A-Za-z0-9_./\-]+)')
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in (".git", ".godot", "build", "android")]
        for fn in filenames:
            if not fn.endswith((".godot", ".cfg", ".tscn", ".gd")):
                continue
            path = os.path.join(dirpath, fn)
            with open(path, "r", encoding="utf-8", errors="replace") as f:
                text = f.read()
            for m in ref_re.finditer(text):
                ref = m.group(1).rstrip(".,;:\"')")
                if not os.path.exists(os.path.join(ROOT, ref)):
                    errors.append(f"Broken res:// reference in {os.path.relpath(path, ROOT)}: res://{ref}")

    # Check basic PNG signatures
    for rel in REQUIRED_FILES:
        if rel.endswith(".png"):
            with open(os.path.join(ROOT, rel), "rb") as f:
                sig = f.read(8)
            if sig != b"\x89PNG\r\n\x1a\n":
                errors.append(f"Invalid PNG signature: {rel}")

    if errors:
        print("VALIDATION FAILED:")
        for e in errors:
            print(" -", e)
        return 1
    print(f"VALIDATION PASSED: {len(REQUIRED_FILES)} required files & all res:// paths verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
