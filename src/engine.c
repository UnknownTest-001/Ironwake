#include "engine.h"
#include "game.h"
#include "mode_2d.h"
#include "procedural.h"
#include <string.h>
#include <time.h>
#ifndef IW_WEB
#include "renderer.h"
#endif
static GameConfig cfg;static GameTime clock_state;static InputState input_state;static PlayerState player_state;static GameState game_state;static ProceduralAssets assets;
void engine_init(void){memset(&cfg,0,sizeof(cfg));memset(&clock_state,0,sizeof(clock_state));memset(&input_state,0,sizeof(input_state));uint32_t seed=(uint32_t)time(NULL)^0x91e10da5u;cfg.world_seed=seed;cfg.viewport_width=1600;cfg.viewport_height=900;#ifdef IW_MODE_2D
cfg.mode=GAME_MODE_2D;
#else
cfg.mode=GAME_MODE_3D;
#endifcfg.enable_hdr=true;cfg.enable_postprocess=true;procedural_generate(&assets,seed);game_init(&game_state,&player_state,seed);mode_2d_init();}
void engine_update(float dt){dt=math3d_clampf(dt,0,.05f);clock_state.delta_seconds=dt;clock_state.total_seconds+=dt;clock_state.frame_index++;game_update(&game_state,&player_state,&input_state,dt,clock_state.total_seconds);input_state.mouse_dx=0;input_state.mouse_dy=0;}
void engine_render(void){
    if(cfg.mode==GAME_MODE_2D){
        mode_2d_render(&game_state,&player_state,clock_state.total_seconds);
        return;
    }
#if !defined(IW_WEB) && !defined(IW_MODE_2D)
    renderer_render(&game_state,&player_state,&clock_state,&assets);
#endif
}
void engine_step(float dt){engine_update(dt);engine_render();}
void engine_set_key(int k,int p){bool v=p!=0;switch(k){case IW_KEY_FORWARD:input_state.forward=v;break;case IW_KEY_BACK:input_state.backward=v;break;case IW_KEY_LEFT:input_state.left=v;break;case IW_KEY_RIGHT:input_state.right=v;break;case IW_KEY_THROTTLE_UP:input_state.throttle_up=v;break;case IW_KEY_THROTTLE_DOWN:input_state.throttle_down=v;break;case IW_KEY_INTERACT:input_state.interact=v;break;case IW_KEY_PAUSE:input_state.pause=v;break;default:break;}}
void engine_set_mouse(float dx,float dy){input_state.mouse_dx+=dx;input_state.mouse_dy+=dy;}
void engine_set_mode(int m){cfg.mode=m?GAME_MODE_2D:GAME_MODE_3D;}
void engine_copy_render_state(float *o,int n){if(!o||n<IW_RENDER_STATE_FLOATS)return;memset(o,0,sizeof(float)*IW_RENDER_STATE_FLOATS);o[0]=cfg.viewport_width;o[1]=cfg.viewport_height;o[2]=(float)clock_state.total_seconds;o[3]=(float)player_state.score;o[4]=player_state.position.x;o[5]=player_state.position.y;o[6]=player_state.position.z;o[7]=player_state.hull_integrity;o[8]=player_state.heading;o[9]=player_state.camera_yaw;o[10]=player_state.camera_pitch;o[11]=player_state.speed;o[12]=game_state.wave_scale;o[13]=game_state.time_of_day;o[14]=(float)game_state.collected_beacons;o[15]=game_state.wind_strength;for(int i=0;i<IW_ISLAND_COUNT;i++){int j=16+i*4;o[j]=game_state.islands[i].center.x;o[j+1]=game_state.islands[i].center.y;o[j+2]=game_state.islands[i].radius;o[j+3]=game_state.islands[i].peak_height;}for(int i=0;i<IW_BEACON_COUNT;i++){int j=112+i*4;o[j]=game_state.beacons[i].position.x;o[j+1]=game_state.beacons[i].position.y;o[j+2]=game_state.beacons[i].position.z;o[j+3]=game_state.beacons[i].active?1:0;}}
uint8_t *engine_get_2d_framebuffer(void){return mode_2d_framebuffer();}
int engine_get_render_state_size(void){return IW_RENDER_STATE_FLOATS;}int engine_get_score(void){return player_state.score;}int engine_get_beacons_remaining(void){return game_beacons_remaining(&game_state);}float engine_get_heading(void){return player_state.heading;}float engine_get_time_of_day(void){return game_state.time_of_day;}float engine_get_hull_integrity(void){return player_state.hull_integrity;}PlayerState *engine_player(void){return &player_state;}GameState *engine_game(void){return &game_state;}const GameConfig *engine_config(void){return &cfg;}
void engine_shutdown(void){
#if !defined(IW_WEB) && !defined(IW_MODE_2D)
renderer_shutdown();
#endif
procedural_free(&assets);mode_2d_shutdown();}
