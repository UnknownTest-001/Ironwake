#include "math3d.h"
#include "water.h"
#include "game.h"
#include "procedural.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

static void test_vectors(void) {
    Vec3 a=vec3_make(3.0f,0.0f,4.0f);
    assert(fabsf(vec3_length(a)-5.0f)<0.0001f);
    assert(fabsf(vec3_length(vec3_normalize(a))-1.0f)<0.0001f);
    Vec3 c=vec3_cross(vec3_make(1,0,0),vec3_make(0,0,1));
    assert(fabsf(c.y+1.0f)<0.0001f);
    Vec2 v=vec2_normalize(vec2_make(5.0f,12.0f));
    assert(fabsf(vec2_length(v)-1.0f)<0.0001f);
}

static void test_matrices(void) {
    Mat4 m=mat4_mul(mat4_translate(vec3_make(5,2,-3)),mat4_scale(vec3_make(2,2,2)));
    Vec3 p=mat4_transform_point(m,vec3_make(1,1,1));
    assert(fabsf(p.x-7.0f)<0.0001f);
    assert(fabsf(p.y-4.0f)<0.0001f);
    assert(fabsf(p.z+1.0f)<0.0001f);
    Mat4 view=mat4_look_at_rh(vec3_make(0,0,5),vec3_make(0,0,0),vec3_make(0,1,0));
    Vec3 origin=mat4_transform_point(view,vec3_make(0,0,0));
    assert(fabsf(origin.z+5.0f)<0.0001f);
    Frustum f=frustum_from_view_projection(mat4_mul(mat4_perspective_rh(1.0f,16.0f/9.0f,0.1f,100.0f),view));
    assert(frustum_sphere_visible(&f,vec3_make(0,0,0),1.0f));
    assert(!frustum_sphere_visible(&f,vec3_make(1000,0,0),1.0f));
}

static void test_water(void) {
    WaterModel a,b;
    water_model_init(&a,1234u);
    water_model_init(&b,1234u);
    float h1=eval_gerstner_height(&a,12.0f,-8.0f,3.0f);
    float h2=eval_gerstner_height(&b,12.0f,-8.0f,3.0f);
    assert(fabsf(h1-h2)<0.000001f);
    Vec3 n=eval_gerstner_normal(&a,12.0f,-8.0f,3.0f);
    assert(fabsf(vec3_length(n)-1.0f)<0.0001f);
    assert(isfinite(h1));
    assert(water_crest_foam(&a,4.0f,7.0f,2.0f)>=0.0f);
}

static void test_world_and_beacons(void) {
    GameState a,b;
    PlayerState pa,pb;
    game_init(&a,&pa,0x12345678u);
    game_init(&b,&pb,0x12345678u);
    assert(a.total_beacons==IW_BEACON_COUNT);
    assert(game_beacons_remaining(&a)==IW_BEACON_COUNT);
    for(int i=0;i<IW_ISLAND_COUNT;i++) {
        assert(fabsf(a.islands[i].center.x-b.islands[i].center.x)<0.000001f);
        assert(fabsf(a.islands[i].center.y-b.islands[i].center.y)<0.000001f);
        assert(a.islands[i].radius>0.0f);
        assert(a.islands[i].peak_height>0.0f);
    }
    for(int i=0;i<IW_BEACON_COUNT;i++) {
        assert(fabsf(a.beacons[i].position.x-b.beacons[i].position.x)<0.000001f);
        assert(fabsf(a.beacons[i].position.z-b.beacons[i].position.z)<0.000001f);
    }
    InputState input;
    memset(&input,0,sizeof(input));
    pa.position=a.beacons[0].position;
    game_update(&a,&pa,&input,1.0f/60.0f,0.0);
    assert(pa.score==1);
    assert(game_beacons_remaining(&a)==IW_BEACON_COUNT-1);
    input.forward=true;
    for(int i=0;i<12;i++) game_update(&a,&pa,&input,1.0f/60.0f,(double)i/60.0);
    assert(pa.speed>0.0f);
    assert(pa.hull_integrity<=100.0f&&pa.hull_integrity>=0.0f);
}

static void test_procedural_assets(void) {
    ProceduralAssets assets;
    assert(procedural_generate(&assets,0xA511E9B3u));
    assert(assets.texture_size==IW_TEXTURE_SIZE);
    assert(assets.cubemap_face_size==IW_CUBEMAP_FACE_SIZE);
    assert(assets.albedo_rgba8!=NULL);
    assert(assets.normal_rgba8!=NULL);
    assert(assets.orm_rgba8!=NULL);
    assert(assets.height_rgba8!=NULL);
    assert(assets.environment_rgba16f!=NULL);
    assert(assets.albedo_rgba8[3]==255);
    assert(assets.normal_rgba8[3]==255);
    procedural_free(&assets);
    assert(assets.albedo_rgba8==NULL);
    assert(assets.environment_rgba16f==NULL);
}

int main(void) {
    test_vectors();
    test_matrices();
    test_water();
    test_world_and_beacons();
    test_procedural_assets();
    puts("Ironwake core tests passed.");
    return 0;
}
