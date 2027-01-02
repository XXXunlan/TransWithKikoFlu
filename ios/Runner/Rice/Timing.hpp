#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

namespace rice {
// Whisper time units are centiseconds at 16 kHz. Keep all edits on that grid.
constexpr int rate=16000, tick=160;
struct Cue { int64_t start,end; };

inline int trimLead(const float* pcm,int frames) {
    int i=0;
    while(i<frames && std::abs(pcm[i])<=.00008f) ++i;
    if(i==frames) return frames;
    // Retain quiet consonants and enough context for the first decoder token.
    return std::max(0,i/tick-75)*tick;
}

struct Timing {
    std::vector<float> rms;
    explicit Timing(const float* pcm,int frames) {
        for(int i=0;i<frames;i+=tick){
            float power=0;
            for(int j=i;j<std::min(i+tick,frames);++j) power+=pcm[j]*pcm[j];
            rms.push_back(std::sqrt(power/tick));
        }
    }
    Cue refine(int64_t begin,int64_t end) const {
        const int limit=(int)rms.size();
        if(begin<0 || begin>=limit) return {-1,-1};
        int a=(int)begin;
        int b=end>begin ? (int)std::min<int64_t>(end,limit) : std::min(a+500,limit);
        // Only move boundaries in demonstrably quiet gaps. A faint continuous
        // whisper or a noisy soundscape keeps its original model timestamps.
        int first=a,last=b;
        while(first<b && rms[first]<.00045f) ++first;
        while(last>first && rms[last-1]<.00045f) --last;
        if(first==b) {
            // Discard a prediction wholly in digital silence, not low speech.
            if(*std::max_element(rms.begin()+a,rms.begin()+b)<.00001f) return {-1,-1};
            return {a,b};
        }
        if(first-a>=32 && last-first>=8) a=first-10;
        if(b-last>=40 && last-first>=8) b=last+16;
        return {a,b};
    }
};
}
