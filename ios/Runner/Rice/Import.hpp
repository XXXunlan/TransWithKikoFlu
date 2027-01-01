#pragma once
#include "Parts.hpp"
#include <memory>
#include <unistd.h>
#ifdef __APPLE__
#include <CommonCrypto/CommonDigest.h>
#else
#include <openssl/sha.h>
#define CC_SHA256_CTX SHA256_CTX
#define CC_SHA256_Init SHA256_Init
#define CC_SHA256_Update SHA256_Update
#define CC_SHA256_Final SHA256_Final
#endif

namespace importer {
constexpr size_t half=540366054;
constexpr const char *digest[]={
    "55b4cd1815b1ce09b15cc3103ffbf63c477b55bf4f96f1069ea2b5627529c23d",
    "4365fb353f8f93c09d9af6e644914860c2ed2b71ce5085baec7550090c4e994e",
    "349ccd0bf48c490707f9042ac2133f8a558561f90fe02331dc8eb711f683fa1f"
};
using File=std::unique_ptr<FILE,decltype(&fclose)>;
inline void requireValid(bool ok,const char* msg){ if(!ok) throw std::runtime_error(msg); }
inline File openRead(const char *path) {
    File f(fopen(path,"rb"),fclose);
    requireValid(bool(f),"无法读取文件。请下载到本机后重新选择。");
    return f;
}
struct Paths {
    const char *model, *temp, *one, *two;
    const char *part(int i)const { return i==1?one:two; }
};
// If only one part arrives, verify and retain it across launches. When the
// other arrives, stream both in order. Never touch the previous model on errors.
// Return the next part number, or 0 if installation succeeded.
template<class Progress>
int run(const Paths& paths,const char* first,const char* second, Progress progress) {
    File a=openRead(first), b(nullptr,fclose);
    parts::Source x(a.get());
    bool whole=false;
    if(!x.compressed) {
        requireValid(fseek(a.get(),0,SEEK_END)==0,"无法读取文件大小。");
        long bytes=ftell(a.get()); rewind(a.get());
        whole=bytes==long(2*half) && x.part==1;
        requireValid(whole||bytes==long(half),"请选择完整的模型 ZIP 或 BIN 文件。");
    }
    requireValid(!whole||!second,"完整模型只需要导入一份。");
    int save=0;
    if(second) b=openRead(second);
    else if(!whole) {
        b.reset(fopen(paths.part(3-x.part),"rb"));
        if(!b) save=x.part;
    }
    parts::Source y(b.get());
    if(b) {
        requireValid(x.part!=y.part,"两份分卷相同，请选择另一份。");
        if(x.part==2) std::swap(x,y);
    }
    const size_t goal=save?half:half*2;
    File out(fopen(paths.temp,"wb"),fclose);
    requireValid(bool(out),"无法创建临时文件，请检查存储空间。");
    try {
        size_t total=0;
        CC_SHA256_CTX hash; CC_SHA256_Init(&hash);
        int last=0;
        auto emit=[&](unsigned char* p,size_t n){
            total+=n;
            requireValid(total<=goal,"模型长度异常，请重新选择配套分卷。");
            CC_SHA256_Update(&hash,p,(unsigned)n);
            requireValid(fwrite(p,1,n,out.get())==n,"写入失败，请检查可用空间。");
            int percent=(int)(total*100/goal);
            if(percent!=last) {last=percent;progress(percent,save);}
        };
        x.stream(emit);
        if(b) y.stream(emit);
        requireValid(total==goal,"模型不完整，请检查文件是否已下载完成。");
        unsigned char d[32]; CC_SHA256_Final(d,&hash);
        char hex[65];for(int i=0;i<32;i++) snprintf(hex+2*i,3,"%02x",d[i]);
        requireValid(!strcmp(hex,digest[save]),"校验未通过，请核对所选的模型分卷。");
        requireValid(fclose(out.release())==0,"写入失败，请检查可用空间。");
        requireValid(rename(paths.temp,save?paths.part(save):paths.model)==0,"无法保存模型文件。");
        if(save)return 3-save;
        unlink(paths.one);unlink(paths.two);
        return 0;
    } catch(...) {out.reset();unlink(paths.temp);throw;}
}
}
