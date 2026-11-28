#pragma once
#include "game/map.h"
#include "render/renderer2d.h"
#include "script/script_runtime.h"
#include "ui/game_ui.h"

namespace smallcap
{
// What the C++ side of Small Cap lends the scripts (Haxe externs in scripts/src/native/):
//
//   smallcap.map.load(name)                 area objects and solid tiles; becomes the drawn map
//   smallcap.render.beginFrame/setCamera/drawTileLayer/draw/drawAnimation/animationFrame/
//                   animationDuration/findSprite/fillRect
//   smallcap.audio.playSfx(name, volume, pitch), playMusic(name)
//   smallcap.ui.commit(state)               the UI document's state (UiState)
struct GameBindings
{
    Renderer2D *renderer = nullptr;
    GameUi *ui = nullptr;
    TileInfo tileInfo;
    // The area loaded last, which drawTileLayer draws
    Map map;
};

void RegisterGameBindings(script::Runtime &runtime, GameBindings &bindings);
} // namespace smallcap
