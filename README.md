# PS5 Remote Play at 120fps on PC
### chiaki-ng + SmoovPlay RIFE interpolation — one-click setup, tested on RTX 5090

Play your PS5 (e.g. GTA 6, locked to 30fps) on your gaming PC at **100–117 fps** with ~35ms end-to-end latency, sharp 1080p, and instant-replay clip recording — no capture card, no paid software.

```
PS5 (GTA 6 @ 30fps, 1080p)
  │  Remote Play stream, H265, 100 Mbps (wired LAN)
  ▼
chiaki-ng  (OpenGL + Zero-Copy + Direct Mapping, frame-tap build from SmoovPlay)
  │  CHIAKI_FRAMETAP=1 shared-memory frame tap
  ▼
SmoovPlay  (RIFE 4.22 full detail · TensorRT · CUDA Graphs · NVDEC)
  │  target 120Hz, FSR sharpening
  ▼
Your monitor @ 100-117fps · ~34ms latency · Ctrl+Alt+R saves the last 30s
```

## Results (RTX 5090 D, GTA 6)

| Metric | Value |
|---|---|
| Interpolated output | 103–117 fps (game renders 30) |
| Latency | 24–38 ms |
| Stream | 1080p, H265, 100 Mbps local bitrate |

## Hardware

- PS5 (any model)
- Gaming PC with a **high-end NVIDIA GPU** (TensorRT path; RTX 4090/5090 class recommended for full-detail RIFE at a 120Hz target). Weaker cards: use `--scale 0.5`
- Both on wired Gigabit LAN
- Any PC gamepad (Steam Controller via its dongle + Steam Input's virtual Xbox pad works great — chiaki forwards the PC-side pad to the PS5)

## Software

| Component | Source |
|---|---|
| SmoovPlay | https://smoovplay.com (bundles the chiaki-ng frame-tap build, the portable pipeline in `app\run.py`, and a bundled Python in `runtime\python`) |
| This repo | launchers + tuned settings + docs |

## Quick start (Windows)

1. Install SmoovPlay. It lands in `%LOCALAPPDATA%\Programs\SmoovPlay`.
2. In chiaki-ng (SmoovPlay's build, `chiaki\chiaki.exe`): register your PS5 once, then set:
   - **Video → Renderer Backend: OpenGL** (Vulkan black-screens with the frame tap — do not use)
   - **Zero-Copy: ON** (off = gray screen, SmoovPlay sees no frames)
   - **Frame Delivery: Direct Mapping** (Frame Queue starves the tap)
   - **Render Preset: High Quality**
   - **Stream → Local Bitrate: 100 Mbps** (default 15 Mbps looks blocky; 100 Mbps also *raised* our fps)
3. Clone this repo anywhere. Edit `smoovplay-settings.json` if your GPU differs.
4. Run `one-click-launch.ps1` (powershell -ExecutionPolicy Bypass -File). It kills leftovers, starts SmoovPlay (waits for the frame tap), starts chiaki, wakes the PS5 and connects. ~2 minutes to picture.
5. Aim your gamepad at the **SmoovPlay window** and play.

## Instant replay (highlights)

SmoovPlay keeps a rolling buffer (`"replay": 30` seconds in settings) with encoders pre-warmed:

- **Ctrl+Alt+R** — save the last 30 s to `%APPDATA%\framegen\saving` (1080p, interpolated, with sound)
- **Ctrl+Alt+B** — save a before/after clip (native vs interpolated)

## Key findings / pitfalls (why this repo exists)

1. **Vulkan + frame tap = black screen.** chiaki-ng must run with `--opengl`.
2. **Zero-Copy must be ON.** With it off, the tap receives nothing (gray screen).
3. **Frame Delivery must stay Direct Mapping.** Frame Queue makes the raw stream smooth but the tap sees nothing.
4. **Raise the local bitrate to 100 Mbps.** At the default 15 Mbps, 1080p is full of compression blocks. Counter-intuitively, output fps also improved (94–107 → 112–115): the decoder works more regularly.
5. **RIFE `--scale 1.0` (full motion detail) holds 90+ fps on a 5090.** Half detail (`0.5`) is the fallback for weaker GPUs.
6. **HDR is a dead end (for now).** chiaki-ng 1.10.x has no HDR stream option, and SmoovPlay's HDR path only activates on an HDR stream. Keep `"hdr": "off"` — `"on"` is an invalid value and hangs startup; valid values are `off/sdr/hdr10`.
7. **Startup order matters.** SmoovPlay must be waiting *before* the PS5 stream starts, or the frame tap misses the stream start ("no picture"). If that happens: quit the stream (Ctrl+O → X → No), reconnect — no restart needed.
8. **`minimize_chiaki: false`** in settings — otherwise SmoovPlay keeps chiaki minimized and any automation/clicking fights it.
9. **4K is a trap on this path** — the display chain falls back to 1080p120 anyway and 4K output stutters hard. Stay at 1080p.
10. **DPI awareness for scripted clicks.** If you automate the double-click on the console row, declare `SetProcessDpiAwareness(2)` first and use proportional coordinates + `ClientToScreen` (see `one-click-launch.ps1`).

## Files

| File | Purpose |
|---|---|
| `one-click-launch.ps1` | Full pipeline: cleanup → SmoovPlay → chiaki → wake & connect (DPI-aware) |
| `start-120fps.cmd` | Just the SmoovPlay interpolation stage (called by the ps1, usable standalone) |
| `smoovplay-settings.json` | Tuned config: RIFE 4.22 lite, TRT engine, CUDA Graphs, FSR sharpen 0.25, 120 Hz, replay 30 s |
| `make-icon.py` | Generates the GTA6-style shortcut icon (optional) |

## Tuning for weaker GPUs

- `--scale 0.5` (half motion detail) in `start-120fps.cmd`
- Target 90 Hz (`--hz 90`) instead of 120 if you can't hold 90 interpolated fps

## License

MIT for the scripts/docs in this repo. SmoovPlay and chiaki-ng are separate projects with their own licenses — get them from their authors.
