#pragma once
#include "game/camera.h"
#include "game/map.h"
#include "game/story_flags.h"
#include "physics2d/collision_world.h"
#include "render/renderer2d.h"
#include "script/ecs/ecs_bindings.h"
#include "script/script_runtime.h"
#include "ui/game_ui.h"

namespace smallcap
{
// The collision category of solid tiles and the map's edges (scripts/src/game/Collision.hx has
// the others)
constexpr UInt32 TILE_CATEGORY = 1;

// What the C++ side of Small Cap lends the scripts (Haxe externs in scripts/src/native/). The
// engine's own bindings come on top: evogine.random, evogine.text, evogine.ecs, which works on
// `ecs` here, and evogine.physics2d, which works on `collision`.
//
//   smallcap.map.load(name)                 the tiles of the scene loaded into `ecs` (its MapInfo);
//                                           it becomes the drawn map, and the collision world
//                                           starts over with its solid tiles
//   smallcap.map.current()                  the area loaded last, without loading it again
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
    // The area's entities, and the scripts' (evogine.ecs)
    script::EcsScene ecs;
    // The area loaded last, which drawTileLayer draws
    Map map;
    // 16 pixel tiles are one Box2D meter
    physics2d::CollisionWorld collision{{static_cast<Float>(TILE)}};
    Camera camera;
    StoryFlags flags;
};

void RegisterGameBindings(script::Runtime &runtime, GameBindings &bindings);
} // namespace smallcap
