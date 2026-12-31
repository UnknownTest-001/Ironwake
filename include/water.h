#ifndef IRONWAKE_WATER_H
#define IRONWAKE_WATER_H
#include "math3d.h"
#include <stdint.h>
#define IW_GERSTNER_WAVE_COUNT 8
typedef struct { Vec2 direction; float amplitude,wavelength,speed,steepness; } GerstnerWave;
typedef struct { GerstnerWave waves[IW_GERSTNER_WAVE_COUNT]; float global_scale; } WaterModel;
void water_model_init(WaterModel *water,uint32_t seed);
float eval_gerstner_height(const WaterModel *water,float x,float z,float time);
Vec3 eval_gerstner_normal(const WaterModel *water,float x,float z,float time);
Vec3 eval_gerstner_displacement(const WaterModel *water,float x,float z,float time);
float water_crest_foam(const WaterModel *water,float x,float z,float time);
#endif
