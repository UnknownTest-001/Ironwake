#ifndef IRONWAKE_GAME_H
#define IRONWAKE_GAME_H
#include <stdbool.h>
#include <stdint.h>
#include "engine.h"
#include "water.h"
#define IW_ISLAND_COUNT 24
#define IW_BEACON_COUNT 10
typedef struct { Vec2 center; float radius,peak_height,shoreline_noise; } Island;
typedef struct { Vec3 position; float phase; bool active,collected; } Beacon;
struct GameState { uint32_t seed; WaterModel water; Island islands[IW_ISLAND_COUNT]; Beacon beacons[IW_BEACON_COUNT]; float weather_phase,wind_strength,wave_scale,time_of_day; int total_beacons,collected_beacons; };
void game_init(GameState *game,PlayerState *player,uint32_t seed); void game_update(GameState *game,PlayerState *player,const InputState *input,float dt,double total_time); float game_island_height(const GameState *game,float x,float z); int game_beacons_remaining(const GameState *game);
#endif
