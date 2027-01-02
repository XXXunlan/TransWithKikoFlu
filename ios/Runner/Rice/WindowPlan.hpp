#pragma once
#include "Timing.hpp"

namespace rice {
// An edge is chosen once, even when the window on its right is processed first.
// Move it up to two seconds earlier to avoid splitting speech. Absolute sample
// positions keep random access and sequential playback on the same timeline.
struct WindowPlan {
    static constexpr int64_t step=26*rate, margin=2*rate;
    std::vector<unsigned char> done;
    std::vector<int64_t> edges;
    size_t completed=0;
    explicit WindowPlan(int64_t frames): done((frames+step-1)/step,0),edges(done.size()+1,-1) {
        edges.front()=0;
        edges.back()=frames;
    }
    size_t next(int64_t positionMs) const {
        if(completed==done.size()) return done.size();
        int64_t at=std::max<int64_t>(0,positionMs)*16;
        size_t pos=std::min(done.size()-1,size_t(at/step));
        if(pos+1<done.size() && edges[pos+1]>=0 && at>=edges[pos+1]) ++pos;
        while(done[pos]) pos=(pos+1)%done.size();
        return pos;
    }
    int64_t readStart(size_t i) const {
        return edges[i]>=0 ? edges[i] : int64_t(i)*step-margin;
    }
    int64_t readEnd(size_t i) const {
        return edges[i+1]>=0 ? edges[i+1] : int64_t(i+1)*step;
    }
    void resolve(size_t edge,const std::vector<float>& samples,int64_t base) {
        if(edges[edge]>=0) return;
        const int64_t target=int64_t(edge)*step;
        int64_t best=target;
        double lowest=1e100;
        // Prefer a 160 ms pause; keep a little context on both sides.
        const int64_t half=8*tick;
        for(int64_t mid=target-half;mid>=target-margin+half;mid-=2*tick){
            auto j=mid-base;
            if(j<half || j+half>(int64_t)samples.size()) continue;
            double energy=0;
            for(int64_t k=j-half;k<j+half;++k) energy+=samples[k]*samples[k];
            if(energy<lowest){lowest=energy;best=mid;}
        }
        // Do not shift a split just to pick a quieter syllable.
        if(lowest>2*half*.002*.002) best=target;
        // Avoid a tiny orphan window at the end of a track.
        if(edges.back()-target<rate) best=std::min(best,target-rate);
        edges[edge]=best;
    }
    void mark(size_t i){if(!done.at(i)){done[i]=1;++completed;}}
};
}
