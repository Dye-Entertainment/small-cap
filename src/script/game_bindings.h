#pragma once
#include "game/camera.h"
#include "game/map.h"
#include "game/story_flags.h"
#include "physics2d/collision_world.h"
#include "render/renderer2d.h"
#include "script/script_runtime.h"
#include "ui/game_ui.h"

namespace smallcap
{
// The collision category of solid tiles and the map's edges (scripts/src/game/Collision.hx has
// the others)
constexpr UInt32 TILE_CATEGORY = 1;

// What the C++ side of Small Cap lends the scripts (Haxe externs in scripts/src/native/). The
// engine's own bindings come on top: evogine.random, evogine.text and evogine.physics2d, which
// works on `collision` here.
//
//   smallcap.map.load(name)                 the area's objects; it becomes the drawn map, and the
//                                           collision world starts over with its solid tiles
//   smallcap.map.roomAt(x, y), roomBounds(room)      dungeon rooms
//   smallcap.flags.set/has/clear, check(condition)   the story flags ("a&!b")
//   smallcap.camera.set/follow/scrollTo/update/isScrolling/shake/x/y/maxX/apply(tick)
//   smallcap.render.beginFrame/setCamera/drawTileLayer/draw/drawAnimation/animationFrame/
//                   animationDuration/findSprite/fillRect, beginSorted/sortKey/endSorted
//   smallcap.audio.playSfx(name, volume, pitch), playMusic(name)
//   smallcap.ui.commit(state)               the UI document's state (UiState)
struct GameBindings
{
    Renderer2D *renderer = nullptr;
    GameUi *ui = nullptr;
    TileInfo tileInfo;
    // The area loaded last, which drawTileLayer draws
    Map map;
    // 16 pixel tiles are one Box2D meter
    physics2d::CollisionWorld collision{{static_cast<Float>(TILE)}};
    Camera camera;
    StoryFlags flags;
};

void RegisterGameBindings(script::Runtime &runtime, GameBindings &bindings);
} // namespace smallcap
