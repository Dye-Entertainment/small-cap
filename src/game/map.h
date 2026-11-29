#pragma once
#include "audio/sound.h"
#include "ecs/core/scene.h"
#include "primitive/axis_aligned_rectangle.h"
#include "render/renderer2d.h"

// Areas: an evogine editor scene (resources/scenes/<name>.scene.json), loaded into the ECS, whose
// MapInfo component names the Tiled map with the ground tiles. What the entities do is up to the
// scripts' systems (scripts/src/game/systems).

#include "compiled/warning_off.h"
#include <string>
#include <vector>
#include "compiled/warning_on.h"

namespace smallcap
{
struct TileInfo
{
    std::vector<UInt8> solid;
    std::vector<UInt8> water;
    std::vector<UInt16> animPartner;
};

struct Map
{
    std::string name;
    std::string title;
    // Track name from the scene's MapInfo ("village", ... or "none")
    std::string musicName;
    Int32 width = 0;
    Int32 height = 0;
    std::vector<UInt16> ground;
    std::vector<UInt8> solid;
    Music music = Music::NONE;
    // Dungeon maps are a grid of screen-sized rooms; the camera snaps to the current room.
    Bool rooms = false;
    TileLayerMesh layer;

    Float PixelWidth() const
    {
        return static_cast<Float>(width * TILE);
    }
    Float PixelHeight() const
    {
        return static_cast<Float>(height * TILE);
    }
};

Bool LoadTileInfo(TileInfo &info);
// The tiles for the scene already loaded into `scene` (its MapInfo entity); `name` is the area's
Bool LoadMap(
    const std::string &name, ecs::Scene &scene, const TileInfo &info, Renderer2D &renderer, Map &out
);

// Dungeon rooms: a grid of screen-sized rooms, numbered row by row
Int32 RoomAt(const Map &map, Float x, Float y);
// The room's rectangle in pixels
primitive::AxisAlignedRectangle RoomBounds(const Map &map, Int32 room);
} // namespace smallcap
