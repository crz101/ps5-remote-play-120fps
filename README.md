# PS5 Remote Play at 120fps on PC
### chiaki-ng + SmoovPlay RIFE interpolation — one-click setup, tested on RTX 5090

Play your PS5 (e.g. GTA 6, locked to 30fps) on your gaming PC at **100–117 fps** with ~35ms end-to-end latency, upscaled-sharp 1080p, and instant-replay clip recording — no capture card, no paid software.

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
Your monitor @ 117fps · 34ms latency · Ctrl+Alt+R saves the last 30s
```

## Results (RTX 5090 D, GTA 6)

| Metric | chiaki stream route | capture route (sweet spot) |
|---|---|---|
| Interpolated output | 103–117 fps (game renders 30) | **120–121 fps** |
| Latency | 24–38 ms | **33–35 ms** |
| Source picture | 1080p H265, 100 Mbps | **1440p NV12 uncompressed** (4K60 also works, see tuning) |
| GPU headroom | ~55% (engine build + interpolation) | — |

## Capture card route (even better quality)

Instead of the Remote Play stream, feed the PS5's HDMI into a USB capture card and let SmoovPlay interpolate that. No network, no codec artifacts, and the controller plugs **directly into the PS5** (no forwarding needed).

**Sweet spot (this repo's `start-capture.cmd`):** capture 2560x1440@60 (NV12) → RIFE half detail → FSR max sharpening → steady HUD → 120 Hz. Measured: 120–121 fps output, 33–35 ms latency, HUD rock-steady.

1. PS5: Settings → System → HDMI → **turn HDCP off** (encrypted signal = black screen / no capture modes).
2. PS5: Settings → Screen and Video → Video Output → 2160p (the card scales; or set 1440p/1080p directly).
3. Wire: PS5 HDMI → card IN; card USB-C → a **10 Gbps+ USB port** (Thunderbolt works); card OUT → your monitor (zero-latency loop-through for competitive play).
4. Controller: wired or Bluetooth **straight to the PS5**.
5. Run `start-capture.cmd`.

### Capture-card tuning table (RTX 5090 D, GTA 6 quality mode 30fps, `--hz 120`)

| Capture size | RIFE detail | Output fps | Latency |
|---|---|---|---|
| 3840x2160 (4K) | full (1.0) | 53 | 82 ms |
| 3840x2160 | half (0.5) | 66 | 55 ms |
| 3840x2160 | quarter (0.25) | 75 | 53 ms |
| **2560x1440** | **half (0.5)** | **120–121** | **33–35 ms** ← sweet spot |

4K tops out around 75 fps on this chain (decode + present cost dominates); 1440p holds a locked 120.

### Capture-card pitfalls (hard-won)

11. **USB link speed gates everything.** On a 5 Gbps or bad-cable link the card degrades to 1080p MJPEG modes only. Plug into a Thunderbolt / USB 10 Gbps+ port and the full mode table appears (2160p144 MJPEG on a UGREEN UG701). Symptom of a slow link: uncompressed modes cap at 720p30, everything above is MJPEG.
12. **One app at a time.** OBS with the card in a scene holds the device even when idle ("in use by another app"). Close OBS before starting SmoovPlay.
13. **Windows Camera Frame Server** can latch onto camera-class devices; `Set-Service FrameServer -StartupType Disabled` if opens mysteriously fail.
14. **Repeated open/kill cycles crash these cards.** After several test loops the device may drop to PnP "Unknown" until physically re-plugged (or a reboot). Normal single-session use is fine.
15. **`--capture-format MJPEG` may fail on the pyav backend even when the card lists it** ("no MJPEG mode"); `--capture-format auto` handles it (raw NV12 first, MJPEG fallback).

### GPU note

An RTX PRO 6000 Blackwell (workstation) measured **18% slower** than a 5090 at the same 4K interpolation job (54 vs 66 fps, 81 vs 49 ms). Don't repurpose your AI workstation card for this — game-class cards win on TensorRT latency.

## Hardware

- PS5 (any model; PS5 Pro untested but should work)
- Gaming PC with a **high-end NVIDIA GPU** (TensorRT path; RTX 4090/5090 class recommended for full-detail RIFE at 120Hz target). Weaker cards: use `--scale 0.5`
- Both on wired Gigabit LAN
- Any controller that works on PC (Steam Controller via its dongle + Steam Input's virtual Xbox pad works great — the PC-side pad is forwarded to the PS5 by chiaki)

## Software

| Component | Source |
|---|---|
| SmoovPlay | https://smoovplay.com (bundles the chiaki-ng frame-tap build + portable runtime + bundled Python) |
| This repo | launchers + tuned settings + docs |

## Quick start (Windows)

1. Install SmoovPlay. It lands in `%LOCALAPPDATA%\Programs\SmoovPlay` with `app\run.py` (portable pipeline) and `runtime\python\python.exe`.
2. In chiaki-ng (SmoovPlay's build in `chiaki\chiaki.exe`): register your PS5 (needs your PSN-linked console PIN once), then set:
   - **Video → Renderer Backend: OpenGL** (Vulkan black-screens with the frame tap — do not use)
   - **Zero-Copy: ON** (off = gray screen, SmoovPlay sees no frames)
   - **Frame Delivery: Direct Mapping** (Frame Queue starves the tap)
   - **Render Preset: High Quality**
   - **Stream → Local Bitrate: 100 Mbps** (default 15 Mbps looks blocky; 100 Mbps also *raised* our fps)
3. Clone this repo anywhere, edit `smoovplay-settings.json` if your GPU differs (see comments).
4. Double-click `one-click-launch.ps1` (or the `.bat` wrapper). It kills leftovers, starts SmoovPlay (waits for the frame tap), starts chiaki, wakes the PS5 and connects. ~2 minutes to picture.
5. Aim your gamepad at the **SmoovPlay window** and play.

## Instant replay (highlights)

SmoovPlay keeps a rolling buffer (`replay: 30` seconds in settings) with hardware encoders pre-warmed:

- **Ctrl+Alt+R** — save the last 30 s to `%APPDATA%\framegen\saving` (1080p, interpolated, with sound)
- **Ctrl+Alt+B** — save a before/after comparison clip (native vs interpolated)

## Key findings / pitfalls (why this repo exists)

1. **Vulkan + frame tap = black screen.** chiaki-ng must run with `--opengl`.
2. **Zero-Copy must be ON.** With it off, the tap receives nothing (gray screen).
3. **Frame Delivery must stay Direct Mapping.** Frame Queue makes the raw stream smooth but the tap sees nothing.
4. **Raise the local bitrate to 100 Mbps.** At the default 15 Mbps, 1080p is full of compression blocks. Counter-intuitively, output fps also improved (94–107 → 112–115) — the decoder works more regularly.
5. **RIFE `--scale 1.0` (full motion detail) holds 90+ fps on a 5090.** Half detail (`0.5`) is the fallback for weaker GPUs.
6. **HDR is a dead end (for now).** chiaki-ng 1.10.x has no HDR stream option, and SmoovPlay's HDR path only activates on an HDR stream. Keep `"hdr": "off"` — `"on"` is an invalid value and hangs startup; valid values are `off/sdr/hdr10`.
7. **Startup order matters.** SmoovPlay must be waiting *before* the PS5 stream starts, or the frame tap misses the stream start and shows "no picture". If that happens: quit the stream (Ctrl+O → X → No), reconnect — no restart needed.
8. **`minimize_chiaki: false`** in settings — otherwise SmoovPlay keeps chiaki minimized and automation/clicking fights it.
9. **4K is a trap on this path** — the display chain falls back to 1080p120 anyway and 4K output stutters hard. Stay at 1080p.
10. **DPI awareness for scripted clicks.** If you automate the double-click on the console row, declare `SetProcessDpiAwareness(2)` first and use proportional coordinates + `ClientToScreen` (see `one-click-launch.ps1`).

## Files

| File | Purpose |
|---|---|
| `one-click-launch.ps1` | Full pipeline: cleanup → SmoovPlay → chiaki → wake & connect (DPI-aware) |
| `start-120fps.cmd` | Just the SmoovPlay interpolation stage (called by the ps1, usable standalone) |
| `smoovplay-settings.json` | Tuned config: RIFE 4.22 lite, TRT engine, CUDA Graphs, FSR sharpen 0.25, 120 Hz, replay 30 s |
| `CAPTURE-ROUTE-4K.md` | **The 4K path**: capture card + SmoovPlay, hardware pitfalls, verified numbers |
| `start-smoovplay-capture-4k.cmd` / `smoovplay-capture-settings.json` | Capture-route launcher + 4K config (UGREEN UG701 tested) |
| `make-icon.py` | Generates the GTA6-style shortcut icon (optional) |

## Tuning for weaker GPUs

- `--scale 0.5` (half motion detail) in `start-120fps.cmd`
- `"vfg_quality": "low"` won't matter unless you switch `interp` to VFG
- Target 90 Hz (`--hz 90`) instead of 120 if you can't hold 90 interpolated fps

## License

MIT for the scripts/docs in this repo. SmoovPlay and chiaki-ng are separate projects with their own licenses — get them from their authors.
