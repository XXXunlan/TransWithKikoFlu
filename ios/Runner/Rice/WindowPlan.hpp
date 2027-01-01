#pragma once
#include <algorithm>
#include <cstdint>
#include <vector>
namespace rice {
// Boundaries are absolute 16 kHz sample positions. A jump reprioritizes work
// after the running call. Once all subsequent windows finish, fill earlier gaps.
struct WindowPlan {
    static constexpr int64_t step=26*16000;
    std::vector<unsigned char> done;
    size_t completed=0;
    explicit WindowPlan(int64_t frames): done((frames+step-1)/step,0) {}
    size_t next(int64_t positionMs) const {
        if(completed==done.size()) return done.size();
        size_t pos=std::min(done.size()-1,size_t(std::max<int64_t>(0,positionMs)/26000));
        while(done[pos]) pos=(pos+1)%done.size();
        return pos;
    }
    void mark(size_t i){if(!done.at(i)){done[i]=1;++completed;}}
};
}
