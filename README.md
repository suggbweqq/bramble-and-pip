# Bramble & Pip

Original 3D collectathon platformer for Android built with **Godot 4.3 (GL Compatibility)**.

## Story
When the rhyme-speaking sorceress **Lady Vexa** snatches Bramble's little sister **Mimi** from **Clover Valley**, Bramble the red panda and his witty sparrow pal **Pip** climb **Whispering Spire** to gather **Star Shards**, **Sun Chimes**, and rescued **Glimps**, outsmart Vexa's **Quiz Tower**, and defeat her atop the spire roof.

## Playable Zones (8)
1. **Clover Valley** — Starter meadow & movement tutorial
2. **Whispering Spire** — Multi-tier hub world with Chime Gates & Portal Pedestals
3. **Sunlit Cove** — Sandy island, lighthouse, ocean swimming & flight pad
4. **Mossfang Marsh** — Misty swamp, giant lily pads, sunken ruins & Beetle Form Shift
5. **Frostbell Peak** — Snowy alpine mountain, icy slopes & giant snowman landmark
6. **Skyroot Canopy** — Giant autumn-gold tree, spiral bridges & sky flight rings
7. **Vexa's Quiz Tower** — Interactive trivia & observation floor
8. **Spire Rooftop** — Multi-phase final boss battle against Lady Vexa

## Moveset & Physics
- Variable-height Jump with coyote time & jump buffer
- Double Jump / Wing Flutter & Glide
- **Strut Mode** (Pip-carry sprint up steep slopes)
- Forward **Roll Attack** & Mid-air **Ground Slam** shockwave
- **Seed Shot** (ranged projectile, forward or backward)
- **Aegis Shield Burst** (golden invincibility dash)
- **Swim & Dive** with oxygen meter
- **Flight Pad** free 3D flying mode
- Smooth third-person **Orbit Camera** with wall collision & touch drag

## Controls
- **Mobile:** Virtual joystick, right-side camera drag, contextual action buttons
- **Desktop:** `WASD`/Arrows move, `Space` jump/flutter/glide, `Shift` Strut Mode, `E` Roll/Ground Slam, `F` Seed Shot, `Q` Aegis Shield, `R` Interact

## Build Android APK
APK builds are automated via GitHub Actions (`.github/workflows/build-android-apk.yml`) producing a signed `arm64-v8a` release APK (`BRAMBLE_AND_PIP.apk`).
