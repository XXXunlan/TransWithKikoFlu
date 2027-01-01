#pragma once
#include <cstdio>
#include <stdexcept>
#include <vector>
#include <cstdint>
#include <cstring>
#include <algorithm>
#if __has_include(<zlib.h>)
#include <zlib.h>
#else
// Public zlib 1.x stream ABI for the arm64 cross-build.
struct z_stream {
    unsigned char *next_in; unsigned avail_in; unsigned long total_in;
    unsigned char *next_out; unsigned avail_out; unsigned long total_out;
    char *msg; void *state;
    void *(*zalloc)(void*,unsigned,unsigned); void (*zfree)(void*,void*);
    void *opaque; int data_type; unsigned long adler,reserved;
};
extern "C" int inflateInit2_(z_stream*,int,const char*,int);
extern "C" int inflate(z_stream*,int);
extern "C" int inflateEnd(z_stream*);
#define inflateInit2(z,w) inflateInit2_(z,w,"1.2.11",sizeof(z_stream))
#endif
namespace parts {
inline unsigned u16(const unsigned char* p) {return p[0]|(unsigned(p[1])<<8);}
inline unsigned u32(const unsigned char* p) {return u16(p)|(u16(p+2)<<16);}
inline void requireValid(bool pass) {
    if(!pass) throw std::runtime_error("无法识别模型分卷。请选择配套的 ZIP 或已解压的 BIN。");
}
// Only read these two known, non-encrypted ZIP members. No filenames are
// passed to the filesystem and all compressed and uncompressed sizes are capped.
struct Source {
    FILE* in;
    int part=0;
    unsigned compressed=0;
    explicit Source(FILE* f):in(f){
        if(!f)return;
        unsigned char h[30];
        requireValid(fread(h,1,30,f)==30);
        if(u32(h)!=0x04034b50){
            part=u32(h)==0x67676d6c?1:2;rewind(f);return;
        }
        for(int i=0;i<12;i++){
            requireValid(u32(h)==0x04034b50 && !(u16(h+6)&9));
            auto len=u16(h+26), extra=u16(h+28), size=u32(h+18);
            requireValid(len>0 && len<512 && size<550000000);
            char name[512]={};
            requireValid(fread(name,1,len,f)==len && fseek(f,extra,SEEK_CUR)==0);
            if(!strcmp(name,"ChickenRice-Part1.bin")) part=1;
            if(!strcmp(name,"ChickenRice-Part2.bin")) part=2;
            if(part) {
                requireValid(u32(h+22)==540366054 && u16(h+8)==8 && size>0);
                compressed=size; return;
            }
            requireValid(fseek(f,size,SEEK_CUR)==0 && fread(h,1,30,f)==30);
        }
        requireValid(false);
    }
    template<class Emit> void stream(Emit emit){
        constexpr size_t n=262144;
        std::vector<unsigned char> buf(n);
        if(!compressed) {
            while(auto used=fread(buf.data(),1,n,in))emit(buf.data(),used);
            requireValid(!ferror(in));return;
        }
        z_stream z={}; requireValid(inflateInit2(&z,-15)==0);
        struct Close {z_stream *s; ~Close(){inflateEnd(s);}} guard{&z};
        std::vector<unsigned char> out(n);
        size_t left=compressed;
        for(;;){
            if(!z.avail_in && left){
                auto count=std::min(n,left);
                requireValid(fread(buf.data(),1,count,in)==count);
                left-=count; z.next_in=buf.data();z.avail_in=(unsigned)count;
            }
            z.next_out=out.data();z.avail_out=n;
            int rc=inflate(&z,0);
            requireValid((rc==0||rc==1) && z.total_out<=540366054);
            if(z.avail_out<n)emit(out.data(),n-z.avail_out);
            if(rc==1)break;
        }
        requireValid(z.total_out==540366054 && z.total_in==compressed);
    }
};
template<class Emit> void read(FILE *a,FILE *b,Emit emit){
    Source x(a),y(b);
    if(b && x.part==2)std::swap(x,y);
    requireValid(x.part==1 && (!b||y.part==2));
    x.stream(emit);
    if(b)y.stream(emit);
}
}

