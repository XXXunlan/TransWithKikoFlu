#pragma once
// Native inference for ASMR Segmenter r18. See Licenses/ASMR-Segmenter.txt.
// All weights are read from the application bundle, never from user audio.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <stdexcept>
#include <vector>

namespace rice {
struct Voice {
    static constexpr int size=512+256+256+64*257+194636;
    std::vector<float> data;
    int reverse[512]{},lo[64]{},hi[64]{};
    explicit Voice(const char* path):data(size) {
        FILE* f=path?std::fopen(path,"rb"):nullptr;
        char header[8];
        bool ok=f && fread(header,1,8,f)==8 && !memcmp(header,"TWKVAD01",8)
                  && fread(data.data(),sizeof(float),size,f)==size;
        if(f) fclose(f);
        if(!ok) throw std::runtime_error("无法加载对白检测器，请关闭对白过滤后重试。");
        for(int i=1;i<512;++i) reverse[i]=(reverse[i>>1]>>1)|((i&1)<<8);
        for(int m=0;m<64;++m){
            const float* w=data.data()+1024+257*m;
            while(lo[m]<257 && !w[lo[m]]) ++lo[m];
            hi[m]=257;
            while(hi[m]>lo[m] && !w[hi[m]-1]) --hi[m];
        }
    }
    struct State {float smooth[2][64]{},h[2][96]{};};
    void spectrum(const float* pcm,int n,int pos,float* out) const {
        float re[512],im[512]={},p[257];
        auto c=data.data()+512,s=c+256;
        for(int i=0;i<512;++i){
            int j=pos+i-256;
            re[reverse[i]]=j>=0 && j<n ? pcm[j]*data[i] : 0;
        }
        for(int d=1;d<512;d*=2)
            for(int j=0;j<512;j+=2*d)
                for(int k=0;k<d;++k){
                    int a=j+k,b=a+d,t=k*(256/d);
                    float r=c[t]*re[b]-s[t]*im[b],v=s[t]*re[b]+c[t]*im[b];
                    re[b]=re[a]-r; im[b]=im[a]-v;
                    re[a]+=r;im[a]+=v;
                }
        for(int i=0;i<257;++i) p[i]=re[i]*re[i]+im[i]*im[i];
        for(int m=0;m<64;++m){
            auto w=data.data()+1024+257*m;
            float sum=0;
            for(int i=lo[m];i<hi[m];++i) sum+=p[i]*w[i];
            out[m]=sum;
        }
    }
    static float sigmoid(float x){return 1.f/(1.f+std::exp(-x));}
    static float dot(const float* a,const float* b,int n) {
        // n is a multiple of four in all dense and recurrent layers.
        float v[4]={};
        for(int i=0;i<n;i+=4)
            for(int j=0;j<4;++j) v[j]+=a[i+j]*b[i+j];
        return (v[0]+v[1])+(v[2]+v[3]);
    }
    void frame(State& state,const float* left,const float* right,int n,int pos,float* prob) const {
        float mel[2][64],x[1024],tmp[1024];
        spectrum(left,n,pos,mel[0]);
        if(left==right) std::copy_n(mel[0],64,mel[1]);
        else spectrum(right,n,pos,mel[1]);
        for(int i=0;i<64;++i){
            float pc[2],lg=0;
            for(int k=0;k<2;++k){
                float a=mel[k][i],&m=state.smooth[k][i];
                m=pos==0 ? a : .96078944f*m+.03921056f*a;
                pc[k]=std::sqrt(a/std::pow(m+1.e-8f,.98f)+2.f)-1.41421356f;
                lg+=std::log10(std::max(a,1.e-10f));
            }
            x[i]=std::max(pc[0],pc[1]); x[64+i]=std::abs(pc[0]-pc[1]);
            x[128+i]=std::clamp(lg*.05f+1.f,0.f,1.f);
        }
        const float* cursor=data.data()+size-194636;
        auto take=[&](int count){auto p=cursor;cursor+=count;return p;};
        int in=3,freq=64;
        for(int out:{32,64,96}){
            auto dw=take(3*in),pw=take(in*out),bias=take(out);
            freq/=2;
            for(int c=0;c<in;++c) for(int j=0;j<freq;++j){
                const float *a=x+2*(c*freq+j),*w=dw+c*3;
                tmp[c*freq+j]=(j?a[-1]*w[0]:0)+a[0]*w[1]+a[1]*w[2];
            }
            for(int o=0;o<out;++o){
                auto y=x+o*freq;
                std::fill_n(y,freq,bias[o]);
                for(int c=0;c<in;++c)
                    for(int j=0;j<freq;++j) y[j]+=tmp[c*freq+j]*pw[o*in+c];
                for(int j=0;j<freq;++j) y[j]*=sigmoid(y[j]);
            }
            in=out;
        }
        auto dense=take(96*768),bias=take(96);
        for(int i=0;i<96;++i){
            float a=bias[i]+dot(x,dense+i*768,768);
            tmp[i]=a*sigmoid(a);
        }
        const float* input=tmp;
        for(auto& h:state.h){
            auto w=take(288*96),r=take(288*96),b=take(576);
            // ONNX GRU gate order z,r,h with linear_before_reset. Update all
            // hidden units at once so every row reads the same old state.
            for(int i=0;i<288;++i){
                x[i]=b[i]+dot(input,w+i*96,96);
                x[i+288]=b[i+288]+dot(h,r+i*96,96);
            }
            for(int i=0;i<96;++i){
                float z=sigmoid(x[i]+x[i+288]),reset=sigmoid(x[i+96]+x[i+384]);
                float candidate=std::tanh(x[i+192]+reset*x[i+480]);
                h[i]=z*h[i]+(1-z)*candidate;
            }
            input=h;
        }
        auto head=take(3*96),base=take(3);
        for(int i=0;i<3;++i) prob[i]=sigmoid(base[i]+dot(input,head+i*96,96));
    }
    bool keep(const float* left,const float* right,int n) const {
        if(n<32000) return true;
        State st{};
        float previous=0;
        for(int pos=0;pos<n;pos+=320){
            float p[3];
            frame(st,left,right,n,pos,p);
            // At startup even silence can score ~0.41. Require more evidence
            // for the first 200 ms, then err on the side of keeping speech.
            float threshold=pos<3200?.55f:.38f;
            if(!(p[0]<.65f) || (previous+p[0])*.5f>=threshold) return true;
            previous=p[0];
        }
        return false;
    }
};
}
