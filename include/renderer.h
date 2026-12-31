#ifndef IRONWAKE_RENDERER_H
#define IRONWAKE_RENDERER_H
#include <stdbool.h>
#include "game.h"
#include "procedural.h"
struct SDL_Window;
bool renderer_init(struct SDL_Window *window); void renderer_render(const GameState *game,const PlayerState *player,const GameTime *time,const ProceduralAssets *assets); void renderer_resize(int width,int height); void renderer_shutdown(void);
#endif
