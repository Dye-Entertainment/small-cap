#pragma once
#include "platform/types.h"

#include "compiled/warning_off.h"
#include <string>
#include <string_view>
#include <unordered_set>
#include "compiled/warning_on.h"

namespace smallcap
{
// The story so far: named flags ("got_sword", "village:12" for an opened chest, ...) and the
// conditions the scenes test against them.
class StoryFlags final
{
  public:
    void Set(std::string_view flag);
    [[nodiscard]] Bool Has(std::string_view flag) const;
    void Clear();
    // "a&!b": flag a set and flag b not set. Empty conditions hold.
    [[nodiscard]] Bool Check(std::string_view condition) const;

  private:
    std::unordered_set<std::string> flags;
};
} // namespace smallcap
