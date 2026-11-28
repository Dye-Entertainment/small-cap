#pragma once
#include "render/renderer2d.h"
#include "script/game_bindings.h"
#include "script/script_runtime.h"
#include "ui/game_ui.h"

namespace smallcap
{
// Small Cap's gameplay lives in Haxe scripts (scripts/, compiled to resources/scripts/game.js).
// This runs them with the game bindings (game_bindings.h). The scripts export
// smallcap.game.tick(down, pressed) and smallcap.game.render(). Natively the scripts reload when
// game.js changes on disk (set SMALLCAP_NO_HOT_RELOAD to turn that off).
class GameScript final
{
  public:
    Bool Initialize(Renderer2D *renderer, GameUi *ui);
    void Shutdown();

    // Button masks: bit 0 left, 1 right, 2 up, 3 down, 4 sword, 5 action, 6 roll, 7 start
    void Tick(UInt32 down, UInt32 pressed);
    void Render();
    void PollReload();

  private:
    void FindEntryPoints();

    script::Runtime runtime;
    GameBindings bindings;
    script::Value tick;
    script::Value render;
};
} // namespace smallcap
