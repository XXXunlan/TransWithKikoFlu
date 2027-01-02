#pragma once
#ifdef __APPLE__
#include <whisper/whisper.h>
#else
#include "whisper.h"
#endif
#include "Voice.hpp"
#include "Timing.hpp"
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdio>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

namespace rice {
inline std::string stamp(int64_t t) {
    char s[48];
    snprintf(s,sizeof(s),"[%02lld:%02lld.%02lld]",(long long)t/6000,(long long)t/100%60,(long long)t%100);
    return s;
}
struct Lyrics {
    std::string text;
    int64_t last=-1;
    std::vector<int64_t> ends;
    void line(int64_t t, int64_t end, std::string s) {
        for (char& c:s) if(c=='\n'||c=='\r'||c=='\t') c=' ';
        auto p=s.find_first_not_of(' ');
        if (p==std::string::npos || t<0) return;
        s=s.substr(p,s.find_last_not_of(' ')-p+1);
        const bool merge=t<=last;
        if(merge) {
            text.back()=' ';
            ends.back()=std::max(ends.back(),end);
        } else {
            text+=stamp(t);
            last=t;
            ends.push_back(end);
        }
        text+=s;
        text+="\n";
    }
};
struct Engine {
    std::unique_ptr<whisper_context,decltype(&whisper_free)> ctx{nullptr,whisper_free};
    std::atomic_bool& stop;
    int threads=2;
    Engine(const char* file,bool metal,std::atomic_bool& flag):stop(flag) {
        auto cp=whisper_context_default_params();
        cp.use_gpu=metal;
        cp.flash_attn=true;
        ctx.reset(whisper_init_from_file_with_params(file,cp));
        if(!ctx) throw std::runtime_error("无法加载模型，请核对文件或改用 CPU。");
    }
    void process(const float* x,size_t n,int64_t offset,Lyrics& out) {
        if(stop) throw std::runtime_error("已取消");
        const int trim=trimLead(x,(int)n);
        if(trim==(int)n) return;
        x+=trim;
        n-=trim;
        offset+=trim;
        const Timing timing(x,(int)n);
        std::vector<float> padded;
        if(n<rate*2) { padded.assign(x,x+n); padded.resize(2*rate); x=padded.data(); }
        auto p=whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
        p.language="ja"; p.translate=true; p.no_context=true;
        p.n_threads=threads; p.no_timestamps=false; p.greedy.best_of=1;
        p.temperature_inc=0; p.print_progress=false; p.print_timestamps=false;
        p.print_realtime=false; p.print_special=false;
        p.abort_callback=[](void *data){return static_cast<std::atomic_bool*>(data)->load();};
        p.abort_callback_user_data=&stop;
        // A window can start with a long non-silent introduction.
        p.max_initial_ts=(float)n/rate;
        const int rc=whisper_full(ctx.get(),p,x,(int)std::max(n,size_t(2*rate)));
        if(stop) throw std::runtime_error("已取消");
        if(rc!=0) throw std::runtime_error("推理失败，请尝试切换到 CPU。");
        for(int i=0; i<whisper_full_n_segments(ctx.get()); ++i){
            auto cue=timing.refine(whisper_full_get_segment_t0(ctx.get(),i),
                                   whisper_full_get_segment_t1(ctx.get(),i));
            if(cue.start>=0) out.line(offset/tick+cue.start,offset/tick+cue.end,
                                      whisper_full_get_segment_text(ctx.get(),i));
        }
    }
};
}
