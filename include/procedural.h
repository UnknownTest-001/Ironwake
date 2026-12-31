#ifndef IRONWAKE_PROCEDURAL_H
#define IRONWAKE_PROCEDURAL_H
#include <stdint.h>
#define IW_TEXTURE_SIZE 512
#define IW_CUBEMAP_FACE_SIZE 256
#define IW_CUBEMAP_FACE_COUNT 6
typedef struct { uint8_t *albedo_rgba8,*normal_rgba8,*orm_rgba8,*height_rgba8; uint16_t *environment_rgba16f; int texture_size,cubemap_face_size; } ProceduralAssets;
int procedural_generate(ProceduralAssets *assets,uint32_t seed); void procedural_free(ProceduralAssets *assets);
float procedural_perlin3(float x,float y,float z,uint32_t seed); float procedural_fbm3(float x,float y,float z,int octaves,float lacunarity,float gain,uint32_t seed);
#endif
