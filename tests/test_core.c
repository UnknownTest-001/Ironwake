#include "math3d.h"
#include "water.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
static void test_vectors(void){Vec3 a=vec3_make(3,0,4);assert(fabsf(vec3_length(a)-5)<.0001f);assert(fabsf(vec3_length(vec3_normalize(a))-1)<.0001f);Vec3 c=vec3_cross(vec3_make(1,0,0),vec3_make(0,0,1));assert(fabsf(c.y+1)<.0001f);}
static void test_matrices(void){Mat4 m=mat4_mul(mat4_translate(vec3_make(5,2,-3)),mat4_scale(vec3_make(2,2,2)));Vec3 p=mat4_transform_point(m,vec3_make(1,1,1));assert(fabsf(p.x-7)<.0001f&&fabsf(p.y-4)<.0001f&&fabsf(p.z+1)<.0001f);Mat4 v=mat4_look_at_rh(vec3_make(0,0,5),vec3_make(0,0,0),vec3_make(0,1,0));Vec3 o=mat4_transform_point(v,vec3_make(0,0,0));assert(fabsf(o.z+5)<.0001f);}
static void test_water(void){WaterModel a,b;water_model_init(&a,1234u);water_model_init(&b,1234u);float h=eval_gerstner_height(&a,12,-8,3);assert(fabsf(h-eval_gerstner_height(&b,12,-8,3))<.000001f);assert(fabsf(vec3_length(eval_gerstner_normal(&a,12,-8,3))-1)<.0001f);assert(isfinite(h));}
int main(void){test_vectors();test_matrices();test_water();puts("Ironwake core tests passed.");return 0;}
