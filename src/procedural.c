#include "procedural.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>

static uint32_t hash32(uint32_t x){x^=x>>16;x*=0x7feb352du;x^=x>>15;x*=0x846ca68bu;x^=x>>16;return x;}
static uint32_t lattice_hash(int x,int y,int z,uint32_t seed){return hash32(seed^(uint32_t)x*0x8da6b343u^(uint32_t)y*0xd8163841u^(uint32_t)z*0xcb1ab31fu);}
static float fade(float t){return t*t*t*(t*(t*6.0f-15.0f)+10.0f);}
static float grad(uint32_t h,float x,float y,float z){
    static const float g[12][3]={{1,1,0},{-1,1,0},{1,-1,0},{-1,-1,0},{1,0,1},{-1,0,1},{1,0,-1},{-1,0,-1},{0,1,1},{0,-1,1},{0,1,-1},{0,-1,-1}};
    const float *v=g[h%12u];return (v[0]*x+v[1]*y+v[2]*z)*0.70710678f;
}
float procedural_perlin3(float x,float y,float z,uint32_t seed){
    int ix=(int)floorf(x),iy=(int)floorf(y),iz=(int)floorf(z);float fx=x-(float)ix,fy=y-(float)iy,fz=z-(float)iz,u=fade(fx),v=fade(fy),w=fade(fz);
    float n000=grad(lattice_hash(ix,iy,iz,seed),fx,fy,fz),n100=grad(lattice_hash(ix+1,iy,iz,seed),fx-1,fy,fz);
    float n010=grad(lattice_hash(ix,iy+1,iz,seed),fx,fy-1,fz),n110=grad(lattice_hash(ix+1,iy+1,iz,seed),fx-1,fy-1,fz);
    float n001=grad(lattice_hash(ix,iy,iz+1,seed),fx,fy,fz-1),n101=grad(lattice_hash(ix+1,iy,iz+1,seed),fx-1,fy,fz-1);
    float n011=grad(lattice_hash(ix,iy+1,iz+1,seed),fx,fy-1,fz-1),n111=grad(lattice_hash(ix+1,iy+1,iz+1,seed),fx-1,fy-1,fz-1);
    float x00=n000+(n100-n000)*u,x10=n010+(n110-n010)*u,x01=n001+(n101-n001)*u,x11=n011+(n111-n011)*u;
    float y0=x00+(x10-x00)*v,y1=x01+(x11-x01)*v;return y0+(y1-y0)*w;
}
float procedural_fbm3(float x,float y,float z,int octaves,float lacunarity,float gain,uint32_t seed){
    float amplitude=0.5f,frequency=1.0f,total=0,weight=0;if(octaves<1)octaves=1;if(octaves>12)octaves=12;
    for(int i=0;i<octaves;i++){total+=procedural_perlin3(x*frequency,y*frequency,z*frequency,seed+(uint32_t)i*1013u)*amplitude;weight+=amplitude;frequency*=lacunarity;amplitude*=gain;}
    return weight>0?total/weight:0;
}
static uint16_t to_half(float f){
    union{float f;uint32_t u;}v={f};uint32_t sign=(v.u>>16)&0x8000u,m=v.u&0x7fffffu;int e=(int)((v.u>>23)&255)-112;
    if(e<=0){if(e<-10)return (uint16_t)sign;m=(m|0x800000u)>>(1-e);return (uint16_t)(sign+((m+0x1000u)>>13));}
    if(e>=31)return (uint16_t)(sign|0x7c00u);
    return (uint16_t)(sign|((uint32_t)e<<10)|((m+0x1000u)>>13));
}
static uint8_t unorm(float x){x=fmaxf(0.0f,fminf(1.0f,x));return (uint8_t)lrintf(x*255.0f);}
static void cube_dir(int face,float u,float v,float *x,float *y,float *z){
    switch(face){case 0:*x=1;*y=-v;*z=-u;break;case 1:*x=-1;*y=-v;*z=u;break;case 2:*x=u;*y=1;*z=v;break;case 3:*x=u;*y=-1;*z=-v;break;case 4:*x=u;*y=-v;*z=1;break;default:*x=-u;*y=-v;*z=-1;break;}
    float n=sqrtf((*x)*(*x)+(*y)*(*y)+(*z)*(*z));*x/=n;*y/=n;*z/=n;
}
static void sky_radiance(float x,float y,float z,uint32_t seed,float *r,float *g,float *b){
    float horizon=powf(fmaxf(0.0f,1.0f-fabsf(y)),1.55f),zenith=powf(fmaxf(0.0f,y),0.65f);
    const float sx=-0.38f,sy=0.46f,sz=-0.80f;float sun=fmaxf(0.0f,x*sx+y*sy+z*sz);
    float rayleigh=0.75f+0.55f*sun*sun,mie=powf(sun,48.0f)*0.85f+powf(sun,420.0f)*5.0f;
    float cloud=procedural_fbm3(x*5.5f+(float)(seed&65535u)*0.001f,y*5.5f,z*5.5f,4,2.0f,0.52f,seed);
    float cloud_mask=fmaxf(0.0f,cloud-0.12f)*0.68f;
    *r=(0.12f+0.22f*horizon+0.18f*zenith)*rayleigh+mie*1.10f+cloud_mask*0.55f;
    *g=(0.23f+0.27f*horizon+0.28f*zenith)*rayleigh+mie*0.82f+cloud_mask*0.58f;
    *b=(0.34f+0.24f*horizon+0.40f*zenith)*rayleigh+mie*0.52f+cloud_mask*0.62f;
}
int procedural_generate(ProceduralAssets *a,uint32_t seed){
    if(!a)return 0;memset(a,0,sizeof(*a));
    const size_t pixels=(size_t)IW_TEXTURE_SIZE*IW_TEXTURE_SIZE;
    const size_t cube=(size_t)IW_CUBEMAP_FACE_COUNT*IW_CUBEMAP_FACE_SIZE*IW_CUBEMAP_FACE_SIZE*4;
    a->albedo_rgba8=(uint8_t*)malloc(pixels*4);a->normal_rgba8=(uint8_t*)malloc(pixels*4);
    a->orm_rgba8=(uint8_t*)malloc(pixels*4);a->height_rgba8=(uint8_t*)malloc(pixels*4);
    a->environment_rgba16f=(uint16_t*)malloc(cube*sizeof(uint16_t));
    if(!a->albedo_rgba8||!a->normal_rgba8||!a->orm_rgba8||!a->height_rgba8||!a->environment_rgba16f){procedural_free(a);return 0;}
    a->texture_size=IW_TEXTURE_SIZE;a->cubemap_face_size=IW_CUBEMAP_FACE_SIZE;
    for(int y=0;y<IW_TEXTURE_SIZE;y++)for(int x=0;x<IW_TEXTURE_SIZE;x++){
        const size_t i=((size_t)y*IW_TEXTURE_SIZE+(size_t)x)*4;float u=(float)x/IW_TEXTURE_SIZE,v=(float)y/IW_TEXTURE_SIZE;
        float base=procedural_fbm3(u*9.0f,v*9.0f,0.73f,4,2.1f,0.48f,seed);
        float detail=procedural_fbm3(u*57.0f,v*57.0f,4.1f,3,2.0f,0.50f,seed+91u);
        float height=0.5f+0.34f*base+0.10f*detail;
        float nx=procedural_fbm3(u*9.0f,v*9.0f,0.73f,4,2.1f,0.48f,seed)-procedural_fbm3((u+1.0f/IW_TEXTURE_SIZE)*9.0f,v*9.0f,0.73f,4,2.1f,0.48f,seed);
        float ny=procedural_fbm3(u*9.0f,v*9.0f,0.73f,4,2.1f,0.48f,seed)-procedural_fbm3(u*9.0f,(v+1.0f/IW_TEXTURE_SIZE)*9.0f,0.73f,4,2.1f,0.48f,seed);
        nx*=40.0f;ny*=40.0f;float nz=1.0f,nn=sqrtf(nx*nx+ny*ny+nz*nz);nx/=nn;ny/=nn;nz/=nn;
        float wear=fmaxf(0.0f,detail*0.6f+0.2f);
        a->albedo_rgba8[i]=unorm((125.0f+base*58.0f+wear*28.0f)/255.0f);
        a->albedo_rgba8[i+1]=unorm((118.0f+base*49.0f+wear*18.0f)/255.0f);
        a->albedo_rgba8[i+2]=unorm((107.0f+base*40.0f+wear*12.0f)/255.0f);a->albedo_rgba8[i+3]=255;
        a->normal_rgba8[i]=unorm(nx*0.5f+0.5f);a->normal_rgba8[i+1]=unorm(ny*0.5f+0.5f);
        a->normal_rgba8[i+2]=unorm(nz*0.5f+0.5f);a->normal_rgba8[i+3]=255;
        a->orm_rgba8[i]=unorm((210.0f-38.0f*wear)/255.0f);
        a->orm_rgba8[i+1]=unorm((155.0f+detail*40.0f)/255.0f);
        a->orm_rgba8[i+2]=unorm((28.0f+wear*32.0f)/255.0f);a->orm_rgba8[i+3]=255;
        a->height_rgba8[i]=unorm(height);a->height_rgba8[i+1]=a->height_rgba8[i+2]=a->height_rgba8[i];a->height_rgba8[i+3]=255;
    }
    for(int face=0;face<IW_CUBEMAP_FACE_COUNT;face++)for(int y=0;y<IW_CUBEMAP_FACE_SIZE;y++)for(int x=0;x<IW_CUBEMAP_FACE_SIZE;x++){
        float u=((float)x+0.5f)/IW_CUBEMAP_FACE_SIZE*2.0f-1.0f,v=((float)y+0.5f)/IW_CUBEMAP_FACE_SIZE*2.0f-1.0f,dx,dy,dz,r,g,b;
        cube_dir(face,u,v,&dx,&dy,&dz);sky_radiance(dx,dy,dz,seed,&r,&g,&b);
        size_t i=(((size_t)face*IW_CUBEMAP_FACE_SIZE*IW_CUBEMAP_FACE_SIZE)+(size_t)y*IW_CUBEMAP_FACE_SIZE+(size_t)x)*4;
        a->environment_rgba16f[i]=to_half(r);a->environment_rgba16f[i+1]=to_half(g);a->environment_rgba16f[i+2]=to_half(b);a->environment_rgba16f[i+3]=to_half(1.0f);
    }
    return 1;
}
void procedural_free(ProceduralAssets *a){if(!a)return;free(a->albedo_rgba8);free(a->normal_rgba8);free(a->orm_rgba8);free(a->height_rgba8);free(a->environment_rgba16f);memset(a,0,sizeof(*a));}
