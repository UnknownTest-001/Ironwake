#ifndef IRONWAKE_ENGINE_H
#define IRONWAKE_ENGINE_H
#include <stdbool.h>
#include <stdint.h>
#include "math3d.h"
#define IW_RENDER_STATE_FLOATS 152
#define IW_FRAMEBUFFER_WIDTH 800
#define IW_FRAMEBUFFER_HEIGHT 600
typedef enum { GAME_MODE_3D=0, GAME_MODE_2D=1 } GameMode;
enum { IW_KEY_FORWARD=0,IW_KEY_BACK=1,IW_KEY_LEFT=2,IW_KEY_RIGHT=3,IW_KEY_THROTTLE_UP=4,IW_KEY_THROTTLE_DOWN=5,IW_KEY_INTERACT=6,IW_KEY_PAUSE=7 };
typedef struct { bool forward,backward,left,right,throttle_up,throttle_down,interact,pause,quit; float mouse_dx,mouse_dy; } InputState;
typedef struct { Vec3 position,velocity,angular_velocity; float heading,pitch,roll,throttle,speed,hull_integrity,fuel,camera_yaw,camera_pitch; int score,collected_beacons; } PlayerState;
typedef struct { double total_seconds; float delta_seconds; uint64_t frame_index; } GameTime;
typedef struct { uint32_t world_seed; int viewport_width,viewport_height; GameMode mode; bool enable_hdr,enable_postprocess; } GameConfig;
typedef struct GameState GameState;
void engine_init(void); void engine_update(float dt); void engine_render(void); void engine_shutdown(void); void engine_step(float dt);
void engine_set_key(int key,int pressed); void engine_set_mouse(float dx,float dy); void engine_set_mode(int mode);
void engine_copy_render_state(float *out_values,int value_count); uint8_t *engine_get_2d_framebuffer(void); int engine_get_render_state_size(void);
int engine_get_score(void); int engine_get_beacons_remaining(void); float engine_get_heading(void); float engine_get_time_of_day(void); float engine_get_hull_integrity(void); float engine_get_speed(void);
PlayerState *engine_player(void); GameState *engine_game(void); const GameConfig *engine_config(void);
uint8_t *engine_get_albedo_texture(void); uint8_t *engine_get_normal_texture(void); uint8_t *engine_get_orm_texture(void); uint8_t *engine_get_height_texture(void); uint16_t *engine_get_environment_cubemap(void); int engine_get_procedural_texture_size(void); int engine_get_cubemap_face_size(void);
#endif
