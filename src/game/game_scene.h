#pragma once
#include "core/scene.h"
#include "input/controls.h"
#include "render/renderer2d.h"
#include "resource/raw_texture.h"
#include "script/game_script.h"
#include "ui/game_ui.h"

#include "compiled/warning_off.h"
#include <future>
#include <string>
#include <vector>
#include "compiled/warning_on.h"

namespace smallcap
{
constexpr Float TICK = 1.0f / 60.0f;

// Runs the game at a fixed 60 Hz: reads the controls and hands each tick to the scripts
// (scripts/, see GameScript), which also draw every frame.
class GameScene final : public core::Scene
{
  public:
    GameScene(Renderer2D *renderer, GameUi *ui);
    ~GameScene() override;
    void Update(const double elapsed_seconds) override;
    void Render() override;

  private:
    GameScript script;
    Bool running = false;
    Controls controls;
    Double accumulator = 0.0;

    // Test hook: SMALLCAP_INPUT="right:60 sword:1 wait:30" drives the controls.
    struct InputStep
    {
        std::string buttons;
        Int32 frames = 0;
    };
    std::vector<InputStep> inputSteps;
    size_t inputIndex = 0;
    Int32 inputFrame = 0;
    void ApplyInputSteps();

    // Test hook: SMALLCAP_SHOTS="120,300" saves screenshots at those ticks, then quits.
    std::vector<Int32> shotTicks;
    std::vector<std::pair<std::string, std::future<resource::RawTexture>>> pendingShots;
    Int32 totalTicks = 0;
    void HandleShots();
};
} // namespace smallcap
