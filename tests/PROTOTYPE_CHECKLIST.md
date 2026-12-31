# Ironwake — Build and Runtime Validation Checklist

## C and build
1. Configure a native non-Windows test build with `IW_BUILD_NATIVE=OFF`.
2. Compile `ironwake_core_compile_check` to validate the shared C simulation source set.
3. Build `ironwake_core_tests` and run it through CTest.
4. Run `python scripts/generate_assets.py` and confirm PNG, ICO and thumbnail dimensions.
5. Build the Emscripten Docker image and check that `game.js` and `game.wasm` are emitted.

## Browser
1. Open the root launcher and verify the 3D and 2D links.
2. Open `/3d/` in a WebGPU-capable browser with cross-origin isolation enabled.
3. Confirm the WASM module initializes and the water shader compiles.
4. Steer with WASD and arrow keys; adjust view with mouse movement after pointer lock.
5. Confirm the vessel moves, pitch/roll respond to wave samples, islands alter the route and beacon collection increments the score.
6. Open `/2d/` and verify the C framebuffer updates through Canvas.
7. Confirm both modes use the same simulation data definitions.

## Windows
1. Run `build_windows.bat` from a Visual Studio Developer Command Prompt.
2. Confirm `game.exe`, `game-2d.exe`, `SDL2.dll` and `wgpu_native.dll` are copied to `dist/windows`.
3. Confirm both executables launch on a supported Windows graphics system.
4. Run `installer/build_installer.bat` with Inno Setup 6 on PATH.
5. Install `IronwakeSetup.exe`, launch each mode from the Start Menu and verify uninstall.

These are validation steps, not claims that every platform-specific test has already passed in this editing environment.
