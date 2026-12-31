#include "engine.h"
#include "game.h"
#include "mode_2d.h"
#include "procedural.h"
#include <string.h>
#include <time.h>

#if !defined(IW_WEB) && !defined(IW_MODE_2D)
#include "renderer.h"
#endif

static GameConfig config;
static GameTime game_time;
static InputState input_state;
static PlayerState player_state;
static GameState game_state;
static ProceduralAssets procedural_assets;

void engine_init(void) {
    memset(&config, 0, sizeof(config));
    memset(&game_time, 0, sizeof(game_time));
    memset(&input_state, 0, sizeof(input_state));

    uint32_t seed = (uint32_t)time(NULL) ^ 0x91e10da5u;
    config.world_seed = seed;
    config.viewport_width = 1600;
    config.viewport_height = 900;
#ifdef IW_MODE_2D
    config.mode = GAME_MODE_2D;
#else
    config.mode = GAME_MODE_3D;
#endif
    config.enable_hdr = true;
    config.enable_postprocess = true;

    if (!procedural_generate(&procedural_assets, seed)) {
        memset(&procedural_assets, 0, sizeof(procedural_assets));
    }
    game_init(&game_state, &player_state, seed);
    mode_2d_init();
}

void engine_update(float dt) {
    dt = math3d_clampf(dt, 0.0f, 0.05f);
    game_time.delta_seconds = dt;
    game_time.total_seconds += dt;
    ++game_time.frame_index;
    game_update(&game_state, &player_state, &input_state, dt, game_time.total_seconds);
    input_state.mouse_dx = 0.0f;
    input_state.mouse_dy = 0.0f;
}

void engine_render(void) {
    if (config.mode == GAME_MODE_2D) {
        mode_2d_render(&game_state, &player_state, game_time.total_seconds);
        return;
    }
#if !defined(IW_WEB) && !defined(IW_MODE_2D)
    renderer_render(&game_state, &player_state, &game_time, &procedural_assets);
#endif
}

void engine_step(float dt) {
    engine_update(dt);
    engine_render();
}

void engine_set_key(int key, int pressed) {
    bool value = pressed != 0;
    switch (key) {
        case IW_KEY_FORWARD: input_state.forward = value; break;
        case IW_KEY_BACK: input_state.backward = value; break;
        case IW_KEY_LEFT: input_state.left = value; break;
        case IW_KEY_RIGHT: input_state.right = value; break;
        case IW_KEY_THROTTLE_UP: input_state.throttle_up = value; break;
        case IW_KEY_THROTTLE_DOWN: input_state.throttle_down = value; break;
        case IW_KEY_INTERACT: input_state.interact = value; break;
        case IW_KEY_PAUSE: input_state.pause = value; break;
        default: break;
    }
}

void engine_set_mouse(float dx, float dy) {
    input_state.mouse_dx += dx;
    input_state.mouse_dy += dy;
}

void engine_set_mode(int mode) {
    config.mode = mode ? GAME_MODE_2D : GAME_MODE_3D;
}

void engine_copy_render_state(float *out, int count) {
    if (!out || count < IW_RENDER_STATE_FLOATS) return;
    memset(out, 0, sizeof(float) * IW_RENDER_STATE_FLOATS);

    out[0] = (float)config.viewport_width;
    out[1] = (float)config.viewport_height;
    out[2] = (float)game_time.total_seconds;
    out[3] = (float)player_state.score;
    out[4] = player_state.position.x;
    out[5] = player_state.position.y;
    out[6] = player_state.position.z;
    out[7] = player_state.pitch;
    out[8] = player_state.heading;
    out[9] = player_state.camera_yaw;
    out[10] = player_state.camera_pitch;
    out[11] = player_state.roll;
    out[12] = game_state.wave_scale;
    out[13] = game_state.time_of_day;
    out[14] = (float)game_state.collected_beacons;
    out[15] = game_state.wind_strength;

    for (int i = 0; i < IW_ISLAND_COUNT; ++i) {
        int base = 16 + i * 4;
        out[base] = game_state.islands[i].center.x;
        out[base + 1] = game_state.islands[i].center.y;
        out[base + 2] = game_state.islands[i].radius;
        out[base + 3] = game_state.islands[i].peak_height;
    }
    for (int i = 0; i < IW_BEACON_COUNT; ++i) {
        int base = 112 + i * 4;
        out[base] = game_state.beacons[i].position.x;
        out[base + 1] = game_state.beacons[i].position.y;
        out[base + 2] = game_state.beacons[i].position.z;
        out[base + 3] = game_state.beacons[i].active ? 1.0f : 0.0f;
    }
}

uint8_t *engine_get_2d_framebuffer(void) {
    return mode_2d_framebuffer();
}

int engine_get_render_state_size(void) { return IW_RENDER_STATE_FLOATS; }
int engine_get_score(void) { return player_state.score; }
int engine_get_beacons_remaining(void) { return game_beacons_remaining(&game_state); }
float engine_get_heading(void) { return player_state.heading; }
float engine_get_time_of_day(void) { return game_state.time_of_day; }
float engine_get_hull_integrity(void) { return player_state.hull_integrity; }
float engine_get_speed(void) { return player_state.speed; }
PlayerState *engine_player(void) { return &player_state; }
GameState *engine_game(void) { return &game_state; }
const GameConfig *engine_config(void) { return &config; }
uint8_t *engine_get_albedo_texture(void) { return procedural_assets.albedo_rgba8; }
uint8_t *engine_get_normal_texture(void) { return procedural_assets.normal_rgba8; }
uint8_t *engine_get_orm_texture(void) { return procedural_assets.orm_rgba8; }
uint8_t *engine_get_height_texture(void) { return procedural_assets.height_rgba8; }
uint16_t *engine_get_environment_cubemap(void) { return procedural_assets.environment_rgba16f; }
int engine_get_procedural_texture_size(void) { return procedural_assets.texture_size; }
int engine_get_cubemap_face_size(void) { return procedural_assets.cubemap_face_size; }

void engine_shutdown(void) {
#if !defined(IW_WEB) && !defined(IW_MODE_2D)
    renderer_shutdown();
#endif
    procedural_free(&procedural_assets);
    mode_2d_shutdown();
}
