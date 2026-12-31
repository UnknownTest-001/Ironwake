#include "engine.h"
#include <stdio.h>
#ifdef IW_WEB
int main(void){engine_init();return 0;}
#else
#include <SDL.h>
#ifndef IW_MODE_2D
#include "renderer.h"
#endif
static int key_action(SDL_Keycode k){switch(k){case SDLK_w:case SDLK_UP:return IW_KEY_FORWARD;case SDLK_s:case SDLK_DOWN:return IW_KEY_BACK;case SDLK_a:case SDLK_LEFT:return IW_KEY_LEFT;case SDLK_d:case SDLK_RIGHT:return IW_KEY_RIGHT;case SDLK_e:return IW_KEY_INTERACT;case SDLK_SPACE:case SDLK_LSHIFT:return IW_KEY_THROTTLE_UP;case SDLK_LCTRL:case SDLK_x:return IW_KEY_THROTTLE_DOWN;case SDLK_ESCAPE:return IW_KEY_PAUSE;default:return -1;}}
int main(int argc,char **argv){(void)argc;(void)argv;if(SDL_Init(SDL_INIT_VIDEO|SDL_INIT_EVENTS|SDL_INIT_TIMER)!=0){fprintf(stderr,"SDL initialization failed: %s\n",SDL_GetError());return 1;}SDL_Window *window=SDL_CreateWindow("Ironwake",SDL_WINDOWPOS_CENTERED,SDL_WINDOWPOS_CENTERED,1600,900,SDL_WINDOW_RESIZABLE|SDL_WINDOW_ALLOW_HIGHDPI);if(!window){SDL_Quit();return 1;}
#ifdef IW_MODE_2D
SDL_Renderer *sdl=SDL_CreateRenderer(window,-1,SDL_RENDERER_ACCELERATED|SDL_RENDERER_PRESENTVSYNC);SDL_Texture *texture=SDL_CreateTexture(sdl,SDL_PIXELFORMAT_RGBA32,SDL_TEXTUREACCESS_STREAMING,IW_FRAMEBUFFER_WIDTH,IW_FRAMEBUFFER_HEIGHT);if(!sdl||!texture){fprintf(stderr,"SDL 2D renderer unavailable: %s\n",SDL_GetError());return 1;}
#else
if(!renderer_init(window)){fprintf(stderr,"WebGPU renderer initialization failed.\n");SDL_DestroyWindow(window);SDL_Quit();return 1;}SDL_SetRelativeMouseMode(SDL_TRUE);
#endif
engine_init();uint64_t prev=SDL_GetPerformanceCounter();int running=1;while(running){SDL_Event e;while(SDL_PollEvent(&e)){if(e.type==SDL_QUIT)running=0;if(e.type==SDL_KEYDOWN||e.type==SDL_KEYUP){if(e.type==SDL_KEYDOWN&&e.key.keysym.sym==SDLK_ESCAPE){running=0;continue;}int k=key_action(e.key.keysym.sym);if(k>=0)engine_set_key(k,e.type==SDL_KEYDOWN);}if(e.type==SDL_MOUSEMOTION)engine_set_mouse((float)e.motion.xrel,(float)e.motion.yrel);if(e.type==SDL_WINDOWEVENT&&e.window.event==SDL_WINDOWEVENT_SIZE_CHANGED){
#ifndef IW_MODE_2D
renderer_resize(e.window.data1,e.window.data2);
#endif
}}uint64_t now=SDL_GetPerformanceCounter();float dt=(float)((double)(now-prev)/(double)SDL_GetPerformanceFrequency());prev=now;engine_update(dt);engine_render();
#ifdef IW_MODE_2D
SDL_UpdateTexture(texture,NULL,engine_get_2d_framebuffer(),IW_FRAMEBUFFER_WIDTH*4);SDL_RenderClear(sdl);SDL_RenderCopy(sdl,texture,NULL,NULL);SDL_RenderPresent(sdl);
#endif
}engine_shutdown();
#ifdef IW_MODE_2D
SDL_DestroyTexture(texture);SDL_DestroyRenderer(sdl);
#endif
SDL_DestroyWindow(window);SDL_Quit();return 0;}
#endif
