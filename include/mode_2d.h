#ifndef IRONWAKE_MODE_2D_H
#define IRONWAKE_MODE_2D_H
#include <stdint.h>
#include "engine.h"
#include "game.h"
void mode_2d_init(void); void mode_2d_render(const GameState *game,const PlayerState *player,double total_time); uint8_t *mode_2d_framebuffer(void); void mode_2d_shutdown(void);
#endif
