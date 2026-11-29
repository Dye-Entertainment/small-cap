#include "script/game_script.h"

#include "script/ecs/ecs_bindings.h"
#include "script/physics2d/physics2d_bindings.h"
#include "utils/logger.h"

#include "compiled/warning_off.h"
#include <cstdlib>
#include "compiled/warning_on.h"

namespace smallcap
{
namespace
{
constexpr const Char *SCRIPT_PATH = "game://scripts/game.js";
} // namespace

Bool GameScript::Initialize(Renderer2D *renderer, GameUi *ui)
{
    bindings.renderer = renderer;
    bindings.ui = ui;
    if (!LoadTileInfo(bindings.tileInfo))
    {
        LOGERROR("Tile info failed to load");
    }
    if (!runtime.Initialize())
    {
        return false;
    }
    RegisterGameBindings(runtime, bindings);
    script::RegisterEcsBindings(runtime, bindings.ecs);
    script::RegisterPhysics2DBindings(runtime, bindings.collision);
    runtime.SetHotReload(std::getenv("SMALLCAP_NO_HOT_RELOAD") == nullptr);
    runtime.OnBeforeReload([this] {
        tick = {};
        render = {};
    });
    runtime.OnAfterReload([this] { FindEntryPoints(); });
    if (!runtime.RunFile(SCRIPT_PATH))
    {
        LOGERROR("Small Cap's scripts failed to start; build them with `haxe build.hxml` in scripts/");
        return false;
    }
    FindEntryPoints();
    return tick.IsFunction();
}

void GameScript::Shutdown()
{
    tick = {};
    render = {};
    runtime.Destroy();
}

void GameScript::FindEntryPoints()
{
    tick = runtime.Global("smallcap.game.tick");
    render = runtime.Global("smallcap.game.render");
    if (!tick.IsFunction() || !render.IsFunction())
    {
        LOGERROR("The scripts did not set smallcap.game.tick and smallcap.game.render");
    }
}

void GameScript::Tick(const UInt32 down, const UInt32 pressed)
{
    tick.Call({runtime.Number(down), runtime.Number(pressed)});
}

void GameScript::Render()
{
    render.Call();
}

void GameScript::PollReload()
{
    runtime.PollReload();
}
} // namespace smallcap
