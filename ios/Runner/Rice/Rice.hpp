#pragma once
#ifdef __APPLE__
#include <whisper/whisper.h>
#else
#include "whisper.h"
#endif
#include "Voice.hpp"
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdio>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

namespace rice {
constexpr int rate=16000, tick=160, window=29*rate;
inline std::string stamp(int64_t t) {
    char s[48];
    snprintf(s,sizeof(s),"[%02lld:%02lld.%02lld]",(long long)t/6000,(long long)t/100%60,(long long)t%100);
    return s;
}
struct Lyrics {
    std::string text;
    int64_t last=-1;
    // Emit just the new UTF-8 suffix. Equal timestamps replace one trailing LF.
    using Notify=void(*)(void*,const char*,bool,int);
    Notify notify=nullptr;
    void* listener=nullptr;
    int lines=0;
    void line(int64_t t, std::string s) {
        for (char& c:s) if(c=='\n'||c=='\r'||c=='\t') c=' ';
        auto p=s.find_first_not_of(' ');
        if (p==std::string::npos || t<0) return;
        s=s.substr(p,s.find_last_not_of(' ')-p+1);
        const bool merge=t<=last;
        if(merge) text.pop_back();
        const size_t start=text.size();
        if(merge) text+=" ";
        else { text+=stamp(t);last=t;++lines; }
        text+=s;
        text+="\n";
        if(notify) notify(listener,text.c_str()+start,merge,lines);
    }
};
// Bound memory and prefer a quiet 120 ms interval when splitting a long recording.
inline size_t cut(const std::vector<float>& x) {
    if(x.size()<window) return x.size();
    size_t split=28*rate;
    double best=1e100;
    for(int i=28*rate; i>=23*rate; i-=tick*2) {
        double e=0;
        for(int j=i-6*tick; j<i+6*tick; ++j) e+=x[j]*x[j];
        if(e<best) { best=e;split=i; }
    }
    return split;
}
// whisper_full uses the context's default state, synchronously. A separate
// cursor per input window prevents duplicates when we drain remaining results.
struct SegmentStream {
    Lyrics& out;
    int64_t offset;
    size_t frames;
    int next=0;
    bool failed=false;
    void drain(whisper_context* ctx){
        const int count=whisper_full_n_segments(ctx);
        while(next<count){
            const int i=next++;
            auto t=whisper_full_get_segment_t0(ctx,i);
            if(t>=0 && t*tick<(int64_t)frames)
                out.line(offset/tick+t,whisper_full_get_segment_text(ctx,i));
        }
    }
    static void added(whisper_context* ctx,whisper_state*,int,void* data) noexcept {
        auto& stream=*static_cast<SegmentStream*>(data);
        if(stream.failed) return;
        try {stream.drain(ctx);} catch(...) {stream.failed=true;}
    }
};
struct Engine {
    std::unique_ptr<whisper_context,decltype(&whisper_free)> ctx{nullptr,whisper_free};
    std::atomic_bool& stop;
    int threads=4;
    Engine(const char* file,bool metal,std::atomic_bool& flag):stop(flag) {
        auto cp=whisper_context_default_params();
        cp.use_gpu=metal;
        cp.flash_attn=true;
        ctx.reset(whisper_init_from_file_with_params(file,cp));
        if(!ctx) throw std::runtime_error("无法加载模型，请核对文件或改用 CPU。");
    }
    void process(const float* x,size_t n,int64_t offset,Lyrics& out) {
        if(stop) throw std::runtime_error("已取消");
        // Skip near-digital silence, not quiet whispers. Keep absolute time.
        if(!std::any_of(x,x+n,[](float a){return std::abs(a)>0.00008f;})) return;
        std::vector<float> padded;
        if(n<rate*2) { padded.assign(x,x+n); padded.resize(2*rate); x=padded.data(); }
        auto p=whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
        p.language="ja"; p.translate=true; p.no_context=true;
        p.n_threads=threads; p.no_timestamps=false; p.greedy.best_of=1;
        p.temperature_inc=0; p.print_progress=false; p.print_timestamps=false;
        p.print_realtime=false; p.print_special=false;
        p.abort_callback=[](void *data){return static_cast<std::atomic_bool*>(data)->load();};
        p.abort_callback_user_data=&stop;
        SegmentStream stream{out,offset,n};
        p.new_segment_callback=SegmentStream::added;
        p.new_segment_callback_user_data=&stream;
        const int rc=whisper_full(ctx.get(),p,x,(int)std::max(n,size_t(2*rate)));
        if(stop) throw std::runtime_error("已取消");
        if(rc!=0) throw std::runtime_error("推理失败，请尝试切换到 CPU。");
        if(stream.failed) throw std::runtime_error("处理字幕失败。");
        stream.drain(ctx.get());
    }
};
struct Track {
    Engine& engine;
    Voice* voice;
    std::vector<float> buffer,left,right;
    int64_t done=0,skipped=0;
    int runs=0;
    Lyrics lrc;
    explicit Track(Engine& e,Voice* v=nullptr):engine(e),voice(v){}
    void feed(const float* samples,size_t n,const float* stereo=nullptr) {
        buffer.insert(buffer.end(),samples,samples+n);
        if(voice && stereo){
            for(size_t i=0;i<n;++i){
                left.push_back(stereo[2*i]);
                right.push_back(stereo[2*i+1]);
            }
        }
        while(buffer.size()>=window) consume(cut(buffer));
    }
    void consume(size_t n) {
        if(engine.stop) throw std::runtime_error("已取消");
        auto a=left.empty()?buffer.data():left.data();
        auto b=right.empty()?buffer.data():right.data();
        if(!left.empty() && left.size()!=buffer.size()) throw std::runtime_error("声道长度不一致");
        if(!std::any_of(buffer.begin(),buffer.begin()+n,[](float x){return std::abs(x)>.00008f;})
            || (voice && !voice->keep(a,b,(int)n))) skipped+=n;
        else {
            engine.process(buffer.data(),n,done,lrc);
            ++runs;
        }
        done+=n;
        buffer.erase(buffer.begin(),buffer.begin()+n);
        if(!left.empty()){
            left.erase(left.begin(),left.begin()+n);
            right.erase(right.begin(),right.begin()+n);
        }
    }
    std::string finish() {
        if(!buffer.empty()) consume(buffer.size());
        return lrc.text;
    }
};
}
