# IRONWAKE

**A coastal exploration, sailing and survival game — C simulation core, WebGPU 3D and Canvas 2D.**

Ironwake is a grounded open-water game about steering a small vessel through a changing sea, navigating around procedurally generated rocky islands and collecting luminous signal beacons. The world is driven by weather, waves, hull response, steering, momentum and navigation—not fantasy powers.

The same C simulation core is compiled to WebAssembly for the browser and linked into native Windows executables.

## Current implementation

- C11 simulation core with vector/matrix math, deterministic procedural world generation and game-state exports.
- Eight directional Gerstner wave layers with CPU height, displacement, normal and crest-foam evaluation.
- Four-point hull sampling for pitch/roll response, velocity drag, steering and island collision response.
- Seeded generation of 24 rocky islands and 10 signal beacons.
- C procedural generation of 512×512 albedo, normal, ORM and height textures, plus a six-face 256×256 RGBA16F sky environment.
- 2D top-down navigation renderer written in C, exposed as an 800×600 RGBA framebuffer and displayed by Canvas.
- 3D browser scene rendered with WebGPU and WGSL using the shared C simulation state.
- Native Windows SDL2 application and wgpu-native surface renderer.
- WGSL source modules for water, instanced PBR, POM, PCF shadows, SSAO, bloom and post-processing.
- Procedural icon, Windows ICO and 1280×720 launcher thumbnail generator.
- Windows CMake and Inno Setup packaging scripts.

The current browser 3D renderer is a functional analytic ocean/coast/vessel pass. The PBR, shadow, SSAO, bloom and depth-of-field shaders are included as complete shader modules, but are not yet assembled into a full multi-pass render graph in both render backends. The native WebGPU renderer currently presents the main water scene pass; the 2D mode is the complete top-down navigation presentation. The project is an actively growing prototype, not a finished commercial-scale open world.

## Repository layout

```text
include/                    Public C engine and game headers
src/                        C engine, simulation, procedural and SDL2 entry points
shaders/                    WGSL water, PBR, shadow, SSAO, bloom and composite shaders
web/                        Browser launcher, WebGPU renderer and 2D Canvas view
assets/                     Generated icon/thumbnail and existing world art
scripts/generate_assets.py  Procedural Pillow asset generator
tests/                      Deterministic C core tests and smoke checklist
installer/                  Inno Setup installer definition and build script
CMakeLists.txt              Emscripten and Windows native build targets
Dockerfile                  Reproducible WASM build and Nginx runtime
railway.json                Railway deployment configuration
```

## Run locally in a browser

Install Docker, then run:

```bash
docker build -t ironwake .
docker run --rm -p 8080:8080 -e PORT=8080 ironwake
```

Open `http://localhost:8080`. The launcher links to `/3d/` and `/2d/`. WebGPU requires a compatible browser and GPU. Cross-origin isolation headers are provided by Nginx.

To build the WebAssembly target directly with Emscripten 4.0.10 or newer:

```bash
python3 scripts/generate_assets.py
emcmake cmake -S . -B build-web -G Ninja -DIW_BUILD_WEB=ON -DIW_BUILD_NATIVE=OFF -DIW_BUILD_TESTS=OFF
cmake --build build-web
```

The generated `game.js` and `game.wasm` are consumed by both browser modes. The C core owns movement, wave state, island/beacon data and the 2D framebuffer. The 3D browser renderer uses WebGPU directly from JavaScript with the WGSL sources in `shaders/`.

## Native Windows executables and installer

Requirements: Visual Studio 2022 C++ build tools, CMake 3.24+, Python 3 with Pillow, vcpkg, PowerShell and Inno Setup 6.

Set `VCPKG_ROOT` to your vcpkg installation, open a Developer Command Prompt, and run:

```bat
build_windows.bat
```

The script installs the SDL2 vcpkg package, downloads the wgpu-native v29.0.1.1 Windows x64 MSVC SDK, generates game assets, configures CMake and builds:

- `dist/windows/game.exe` — SDL2 + native wgpu-native 3D renderer.
- `dist/windows/game-2d.exe` — SDL2 top-down navigation build.

Then run:

```bat
installer\build_installer.bat
```

The Inno Setup definition creates `dist/installer/IronwakeSetup.exe` with both executables, SDL2 and wgpu-native runtime DLLs, shaders, icon, Start Menu shortcuts, optional Desktop shortcut and an uninstaller.

## Controls

| Input | Action |
|---|---|
| W / Up | Increase forward throttle |
| S / Down | Reverse / reduce throttle |
| A / Left | Turn port |
| D / Right | Turn starboard |
| Space / Left Shift | Throttle up |
| Left Ctrl / X | Throttle down |
| Mouse | Look around in 3D |
| Click canvas | Capture pointer for mouse-look |
| Escape | Return to the launcher |

The 2D view uses the same steering/throttle inputs and provides a top-down radar-style chart.

## Test the C core

```bash
cmake -S . -B build-tests -DIW_BUILD_NATIVE=OFF -DIW_BUILD_TESTS=ON
cmake --build build-tests
ctest --test-dir build-tests --output-on-failure
```

The GitHub Actions workflow compiles the complete shared C source set, runs vector/matrix/frustum, Gerstner, deterministic world/beacon and procedural texture tests, then builds the Emscripten Docker image on pushes to `main`.

## Deployment

Railway is configured to build from the repository Dockerfile. Nginx listens on Railway's `PORT`, serves `/healthz` for health checks and sends:

- `Cross-Origin-Opener-Policy: same-origin`
- `Cross-Origin-Embedder-Policy: require-corp`
- `Cross-Origin-Resource-Policy: same-origin`

No Cloudflare dependency is used by this deployment.
