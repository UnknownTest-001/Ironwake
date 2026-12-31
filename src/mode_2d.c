#include "mode_2d.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>
static uint8_t fb[IW_FRAMEBUFFER_WIDTH*IW_FRAMEBUFFER_HEIGHT*4];
static void px(int x,int y,int r,int g,int b){if(x<0||y<0||x>=IW_FRAMEBUFFER_WIDTH||y>=IW_FRAMEBUFFER_HEIGHT)return;size_t i=((size_t)y*IW_FRAMEBUFFER_WIDTH+x)*4;fb[i]=(uint8_t)r;fb[i+1]=(uint8_t)g;fb[i+2]=(uint8_t)b;fb[i+3]=255;}
static void clear(int r,int g,int b){for(size_t i=0;i<(size_t)IW_FRAMEBUFFER_WIDTH*IW_FRAMEBUFFER_HEIGHT;i++){fb[i*4]=r;fb[i*4+1]=g;fb[i*4+2]=b;fb[i*4+3]=255;}}
static void line(int x0,int y0,int x1,int y1,int r,int g,int b){int dx=abs(x1-x0),sx=x0<x1?1:-1,dy=-abs(y1-y0),sy=y0<y1?1:-1,e=dx+dy;for(;;){px(x0,y0,r,g,b);if(x0==x1&&y0==y1)break;int q=2*e;if(q>=dy){e+=dy;x0+=sx;}if(q<=dx){e+=dx;y0+=sy;}}}
static void circle(int cx,int cy,int radius,int r,int g,int b){for(int a=0;a<360;a++){float t=a*.0174532925f;px(cx+(int)(cosf(t)*radius),cy+(int)(sinf(t)*radius),r,g,b);}}
static void fill_circle(int cx,int cy,int radius,int r,int g,int b){for(int y=-radius;y<=radius;y++){int span=(int)sqrtf((float)(radius*radius-y*y));for(int x=-span;x<=span;x++)px(cx+x,cy+y,r,g,b);}}
static Vec2 screen(Vec2 p,Vec2 o,float s){return vec2_make(400+(p.x-o.x)*s,300+(p.y-o.y)*s);}
void mode_2d_init(void){clear(8,29,39);}
void mode_2d_render(const GameState *g,const PlayerState *p,double t){if(!g||!p)return;clear(8,29,39);Vec2 o=vec2_make(p->position.x,p->position.z);for(int r=1;r<=13;r++)circle(400,300,r*23,23,69,80);for(int band=0;band<20;band++)for(int x=0;x<798;x+=4){float ph=(float)t*.8f+x*.018f+band*.33f;int y=105+band*20+(int)(sinf(ph)*4);line(x,y,x+3,y+1,25,84,94);}for(int i=0;i<IW_ISLAND_COUNT;i++){const Island *is=&g->islands[i];Vec2 q=screen(is->center,o,.34f);int r=(int)(is->radius*.34f);if(r<2)r=2;fill_circle((int)q.x,(int)q.y,r,69,80,72);circle((int)q.x,(int)q.y,r,137,139,116);}for(int i=0;i<IW_BEACON_COUNT;i++){const Beacon *b=&g->beacons[i];if(!b->active)continue;Vec2 q=screen(vec2_make(b->position.x,b->position.z),o,.34f);float pulse=.5f+.5f*sinf((float)t*2.7f+b->phase);circle((int)q.x,(int)q.y,4+(int)(pulse*4),84,217,224);fill_circle((int)q.x,(int)q.y,2,193,251,246);}circle(400,300,14,229,225,207);fill_circle(400,300,5,232,226,209);Vec2 h=vec2_make(sinf(p->heading),-cosf(p->heading));line(400,300,400+(int)(h.x*36),300+(int)(h.y*36),244,188,109);int hull=(int)(p->hull_integrity*2.2f),fuel=(int)(p->fuel*1.5f);for(int x=0;x<hull;x++)for(int y=12;y<17;y++)px(14+x,y,82,178,160);for(int x=0;x<fuel;x++)for(int y=23;y<27;y++)px(14+x,y,207,164,98);for(int i=0;i<p->score;i++)fill_circle(782-(i%10)*13,18+(i/10)*13,3,93,219,226);}
uint8_t *mode_2d_framebuffer(void){return fb;}
void mode_2d_shutdown(void){memset(fb,0,sizeof(fb));}
