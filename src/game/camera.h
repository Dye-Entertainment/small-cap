#pragma once
#include "render/renderer2d.h"

namespace smallcap
{
// The view onto the area (a 240x160 window in game pixels): following the player inside the map,
// sliding from room to room in dungeons, and shaking.
class Camera final
{
  public:
    // The map's size in pixels, which Follow keeps the view inside
    void SetBounds(Float width, Float height);
    // Moves the view's top-left corner there, ending any scroll
    void Set(Float x, Float y);
    // Centres the view on the point, kept inside the map
    void Follow(Float x, Float y);
    // Slides to (x, y) over `duration` seconds, easing in and out
    void ScrollTo(Float x, Float y, Float duration);
    // Advances the scroll and the shake by `delta_time` seconds
    void Update(Float delta_time);
    [[nodiscard]] Bool IsScrolling() const
    {
        return scrolling;
    }
    // Shakes for `seconds` (replacing a shake in progress)
    void Shake(Float seconds);

    [[nodiscard]] Float X() const
    {
        return x;
    }
    [[nodiscard]] Float Y() const
    {
        return y;
    }
    // How far right / down the view can go inside the map
    [[nodiscard]] Float MaxX() const;
    [[nodiscard]] Float MaxY() const;

    // Points the renderer at the view, shaken by a pattern that changes every tick
    void Apply(Renderer2D &renderer, UInt32 tick) const;

  private:
    Float width = 0.0f;
    Float height = 0.0f;
    Float x = 0.0f;
    Float y = 0.0f;
    Float shake = 0.0f;
    Bool scrolling = false;
    Float scrollTime = 0.0f;
    Float scrollDuration = 0.0f;
    Float fromX = 0.0f;
    Float fromY = 0.0f;
    Float toX = 0.0f;
    Float toY = 0.0f;
};
} // namespace smallcap
