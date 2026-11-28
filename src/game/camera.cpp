#include "game/camera.h"

#include "math/evogine_math.h"

#include "compiled/warning_off.h"
#include <algorithm>
#include "compiled/warning_on.h"

namespace smallcap
{
void Camera::SetBounds(const Float map_width, const Float map_height)
{
    width = map_width;
    height = map_height;
}

void Camera::Set(const Float new_x, const Float new_y)
{
    x = new_x;
    y = new_y;
    scrolling = false;
}

Float Camera::MaxX() const
{
    return std::max(0.0f, width - SCREEN_W);
}

Float Camera::MaxY() const
{
    return std::max(0.0f, height - SCREEN_H);
}

void Camera::Follow(const Float target_x, const Float target_y)
{
    x = math::Clamp(target_x - SCREEN_W * 0.5f, 0.0f, MaxX());
    y = math::Clamp(target_y - SCREEN_H * 0.5f, 0.0f, MaxY());
}

void Camera::ScrollTo(const Float target_x, const Float target_y, const Float duration)
{
    scrolling = true;
    scrollTime = 0.0f;
    scrollDuration = std::max(duration, 0.001f);
    fromX = x;
    fromY = y;
    toX = target_x;
    toY = target_y;
}

void Camera::Update(const Float delta_time)
{
    shake = std::max(0.0f, shake - delta_time);
    if (!scrolling)
    {
        return;
    }
    scrollTime += delta_time;
    const Float k = std::min(1.0f, scrollTime / scrollDuration);
    // Smoothstep
    const Float eased = k * k * (3.0f - 2.0f * k);
    x = fromX + (toX - fromX) * eased;
    y = fromY + (toY - fromY) * eased;
    if (k >= 1.0f)
    {
        scrolling = false;
    }
}

void Camera::Shake(const Float seconds)
{
    shake = seconds;
}

void Camera::Apply(Renderer2D &renderer, const UInt32 tick) const
{
    Float shake_x = 0.0f;
    Float shake_y = 0.0f;
    if (shake > 0.0f)
    {
        shake_x = static_cast<Float>(static_cast<Int32>((tick * 7) % 5) - 2);
        shake_y = static_cast<Float>(static_cast<Int32>((tick * 3) % 3) - 1);
    }
    renderer.SetCamera(x + shake_x, y + shake_y);
}
} // namespace smallcap
