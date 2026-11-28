#include "game/story_flags.h"

namespace smallcap
{
void StoryFlags::Set(const std::string_view flag)
{
    flags.emplace(flag);
}

Bool StoryFlags::Has(const std::string_view flag) const
{
    return flags.count(std::string(flag)) != 0;
}

void StoryFlags::Clear()
{
    flags.clear();
}

Bool StoryFlags::Check(const std::string_view condition) const
{
    size_t start = 0;
    while (start <= condition.size())
    {
        size_t end = condition.find('&', start);
        if (end == std::string_view::npos)
        {
            end = condition.size();
        }
        const std::string_view part = condition.substr(start, end - start);
        if (!part.empty())
        {
            const Bool negated = part.front() == '!';
            const Bool set = Has(negated ? part.substr(1) : part);
            if (set == negated)
            {
                return false;
            }
        }
        start = end + 1;
    }
    return true;
}
} // namespace smallcap
