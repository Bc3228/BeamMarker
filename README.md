# BeamMarker - ESO Addon

Shows a **BIG ASS BEAM** shooting up from targets marked with the Target Marker system in Elder Scrolls Online.

![ESO](https://img.shields.io/badge/Game-Elder%20Scrolls%20Online-blue)
![Version](https://img.shields.io/badge/Version-1.4-green)

## What It Does

When you or your group leader places a Target Marker on an enemy (hold Tab → select icon), this addon draws a massive colored beam shooting UP from that target into the sky.

**The Problem It Solves:** Default target marker icons are small and hard to see in chaotic fights (trials, PvP). A giant beam makes marked targets IMPOSSIBLE to miss.

## Installation

1. Download and extract to: `Documents/Elder Scrolls Online/live/AddOns/BeamMarker/`
2. (Optional) Install these libraries for better zone handling:
   - [Lib3D](https://www.esoui.com/downloads/info2914-Lib3D.html)
   - [LibGPS](https://www.esoui.com/downloads/info601-LibGPS.html)
   - [LibMapPing](https://www.esoui.com/downloads/info1302-LibMapPing.html)

## Commands

| Command | Description |
|---------|-------------|
| `/bm` | Show help and status |
| `/bm on` | Enable beams |
| `/bm off` | Disable beams |
| `/bm toggle` | Toggle on/off |
| `/bm test` | Create a test beam on yourself |
| `/bm pulse` | Toggle pulsing glow effect |
| `/bm height #` | Set beam height (1-500 meters) |
| `/bm width #` | Set beam width (1-50 meters) |
| `/bm debug` | Show debug info |

## Marker Colors

The beam color matches the Target Marker icon:

| Marker | Color |
|--------|-------|
| 1 - Triangle | Orange |
| 2 - Skull | Gray |
| 3 - Star | Yellow |
| 4 - Shield | Blue |
| 5 - Gem | Green |
| 6 - Swords | Red |
| 7 - Moon | Purple |
| 8 - Skull 2 | Pink |

## Technical Details

- Uses ESO's `3DRenderSpace` API for world positioning
- `WorldPositionToGuiRender3DPosition()` for coordinate conversion
- `Set3DLocalDimensions()` to size the beam in meters
- 30fps update loop for smooth tracking
- Handles zone transitions automatically

## Author

Brandon

## License

Free to use and modify.
