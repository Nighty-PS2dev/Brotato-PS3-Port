# Brotato-PS3-Port
Es un port de brotato en su ultima version con sus dlc incluidos para PS3

## Estado del port nativo actual

# Brotato PS3 base-game slice

This is a native C++ PSL1GHT slice for a 1280x720 PS3 display. It now runs three short Crash Zone waves using the base wave durations and spawn groups, awards gold and XP from pickups, opens level-up choices, and shows a between-wave shop. The shop uses original base-game Coffee, Helmet, and Cake icons; purchase costs and effects use their base item values in a simplified single-player economy. The title artwork, animated potato, Baby Aliens and Chasers, pistol, projectiles, and materials are decoded from PNGs with PSL1GHT's PNGDEC module.

The extracted asset set is limited to the base game. `tools/prepare_assets.py` composes the six base title-screen layers into one 1280x720 image, creates the local PS3 icon, and writes a manifest for the selected resources. It rejects any selected path containing a DLC marker. Generated game artwork and package files are ignored by Git; the source archive is never copied into this repository.

This remains a slice, not a full rewrite of every base-game scene or system. Waves 1–3 are represented; waves 4–20, the complete shop pricing and inventory rules, character selection, the full enemy and weapon roster, saves, co-op, audio, and the rest of the base-game UI still need implementation. Package launch and graphics performance still need a PS3 or RPCS3 run.

## Prepare the base-game assets

```powershell
python .\tools\prepare_assets.py C:\Users\Usuario\Desktop\Brotato.zip --ffmpeg C:\ffmpeg\bin\ffmpeg.exe
```

## Build

Set `BROTATO_PSDK_ROOT` to the SDK folder that contains `psl1ght`, `ps3dev`, and `MinGW`, prepare the assets once, then run:

```powershell
.\tools\build.ps1
```

The script builds `brotato_ps3.pkg` in this directory. Install it on a PS3 setup that supports homebrew packages. No console or emulator was available here for an on-device run.

## Controls

- Left stick or D-pad: move and choose menu items
- Cross: select, resume, or choose an upgrade
- Start: pause or resume
- Circle: return to the menu
