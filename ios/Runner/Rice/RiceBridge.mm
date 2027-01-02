#import "RiceBridge.h"
#import <AudioToolbox/AudioToolbox.h>
#include "WindowPlan.hpp"
#include "Rice.hpp"
#include "Thermal.hpp"
#include <time.h>
#include "Import.hpp"
#include <unistd.h>
#include <sys/stat.h>
#include <cstring>
namespace {
NSString *folder() { return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support"]; }
NSString *model() { return [folder() stringByAppendingPathComponent:@"Rice-v2-Q5.bin"]; }
BOOL ready() { return [[NSFileManager defaultManager] fileExistsAtPath:model()]; }
NSString *pending(int part) {
    return [folder() stringByAppendingPathComponent:part==1?@"Part1.verified":@"Part2.verified"];
}
BOOL exists(NSString *path){return [[NSFileManager defaultManager] fileExistsAtPath:path];}
int missingPart(){return exists(pending(1))?2:(exists(pending(2))?1:0);}
struct Scope {
    NSURL *url; bool access;
    Scope(NSURL* u):url(u),access([u startAccessingSecurityScopedResource]) {}
    ~Scope(){ if(access) [url stopAccessingSecurityScopedResource]; }
};
void riceCheck(bool pass,const char *message) { if(!pass) throw std::runtime_error(message); }
int installModel(NSArray<NSURL*> *urls,void (^progress)(int,int)) {
    riceCheck(urls.count==1||urls.count==2,"请选择一份或两份配套模型文件。");
    Scope one(urls[0]),two(urls.count==2 ? urls[1] : nil);
    riceCheck([[NSFileManager defaultManager] createDirectoryAtPath:folder() withIntermediateDirectories:YES attributes:nil error:nullptr],
          "无法创建模型目录。");
    const std::string full(model().fileSystemRepresentation);
    const std::string temp([model() stringByAppendingPathExtension:@"tmp"].fileSystemRepresentation);
    const std::string part1(pending(1).fileSystemRepresentation),part2(pending(2).fileSystemRepresentation);
    const std::string first(one.url.path.fileSystemRepresentation);
    const std::string second(two.url ? two.url.path.fileSystemRepresentation : "");
    return importer::run({full.c_str(),temp.c_str(),part1.c_str(),part2.c_str()},
                         first.c_str(),two.url?second.c_str():nullptr,
                         [&](int pct,int save){progress(pct,save);});
}
struct Audio {
    ExtAudioFileRef file=nullptr;
    ~Audio(){ if(file) ExtAudioFileDispose(file); }
};

using Emit=void (^)(NSDictionary*);
void translate(NSURL* url,NSDictionary *args,std::atomic_bool& stop,
               std::atomic<int64_t>& cursor,Emit emit) {
    Scope scope(url);
    Audio a;
    riceCheck(!ExtAudioFileOpenURL((__bridge CFURLRef)url,&a.file),"无法解码该音轨，请使用本地 MP3、M4A、WAV 或 FLAC。");
    AudioStreamBasicDescription src{};
    UInt32 sz=sizeof src;
    riceCheck(!ExtAudioFileGetProperty(a.file,kExtAudioFileProperty_FileDataFormat,&sz,&src),"无法读取音频信息。");
    UInt32 ch=src.mChannelsPerFrame;
    riceCheck(ch>0 && ch<=8 && src.mSampleRate>0,"声道数或采样率不受支持。");
    SInt64 frames=0;sz=sizeof frames;
    riceCheck(!ExtAudioFileGetProperty(a.file,kExtAudioFileProperty_FileLengthFrames,&sz,&frames)
          && frames>0,"无法确定音轨长度，请先下载完整文件。");
    const auto total=(int64_t)std::llround(frames*16000.0/src.mSampleRate);
    riceCheck(total>0 && total<=16000LL*3600*100,"音轨长度异常或超过 100 小时。");
    AudioStreamBasicDescription pcm={16000,kAudioFormatLinearPCM,kAudioFormatFlagIsFloat|kAudioFormatFlagIsPacked,
                                     4*ch,1,4*ch,ch,32,0};
    riceCheck(!ExtAudioFileSetProperty(a.file,kExtAudioFileProperty_ClientDataFormat,sizeof pcm,&pcm),"无法转换为 16 kHz。");
    riceCheck(ready(),"请先导入海南鸡 Q5 模型。");
    rice::Engine engine(model().fileSystemRepresentation,[args[@"metal"] boolValue],stop);
    const bool cool=[args[@"cool"] boolValue],listen=[args[@"listen"] boolValue];
    std::unique_ptr<rice::Voice> vad;
    if([args[@"vad"] boolValue]){
        NSString* path=[[NSBundle mainBundle] pathForResource:@"Speech" ofType:@"dat"];
        vad=std::make_unique<rice::Voice>(path.fileSystemRepresentation);
    }
    rice::WindowPlan plan(total);
    std::vector<float> buf(8192*ch),mono,left,right;
    const bool stereo=vad && ch==2;
    // Carry the tail past a quiet split into the next window, rather than
    // repeatedly seeking a compressed stream while decoding sequentially.
    int64_t base=0;
    bool ran=false;
    int64_t head=0;
    while(plan.completed<plan.done.size()) {
        @autoreleasepool {
            bool paused=false;
            while(!stop){
                const int heat=(int)[NSProcessInfo processInfo].thermalState;
                const auto at=listen ? cursor.load() : 0;
                const auto next=plan.next(at);
                const bool ahead=listen && plan.readStart(next)>at*16+35*rice::rate;
                auto policy=rice::policy(cool,heat,ran&&!paused,ahead);
                if(policy.pause){
                    if(!paused) emit(@{@"cooling":@YES});
                    paused=true;usleep(100000);continue;
                }
                engine.threads=policy.threads;
                for(int ms=0;ms<policy.delayMs && !stop;ms+=100) {
                    if(listen && std::abs(cursor.load()-at)>2500) break;
                    usleep(100000);
                }
                break;
            }
            riceCheck(!stop,"已取消");
            const int64_t at=listen?cursor.load():0;
            const size_t i=plan.next(at);
            const auto from=plan.readStart(i),until=plan.readEnd(i);
            if(from!=base) {
                mono.clear();left.clear();right.clear();
                const auto srcFrame=(SInt64)std::llround(from*src.mSampleRate/16000.0);
                riceCheck(!ExtAudioFileSeek(a.file,srcFrame),"无法定位到目标音频片段。");
                base=head=from;
            }
            while(head<until&&!stop) {
                AudioBufferList list={1,{{ch,(UInt32)(buf.size()*4),buf.data()}}};
                UInt32 n=(UInt32)std::min<int64_t>(8192,until-head);
                riceCheck(!ExtAudioFileRead(a.file,&n,&list),"读取音频失败。");
                if(!n){
                    riceCheck(total-head<16000,"音频未下载完整或解码中断。");
                    break;
                }
                for(UInt32 j=0;j<n;++j){
                    double x=0; for(UInt32 k=0;k<ch;++k) x+=buf[j*ch+k];
                    mono.push_back((float)(x/ch));
                    if(stereo){left.push_back(buf[2*j]);right.push_back(buf[2*j+1]);}
                }
                head+=n;
            }
            riceCheck(!stop,"已取消");
            plan.resolve(i,mono,base);
            plan.resolve(i+1,mono,base);
            // A seek just before the nominal edge can land in the next window.
            if(plan.next(at)!=i){ran=false;continue;}
            const auto start=plan.edges[i],end=plan.edges[i+1];
            const auto skip=start-base;
            const auto n=std::min(head,end)-start;
            riceCheck(skip>=0 && n>=0 && skip+n<=(int64_t)mono.size(),"音轨长度异常。");
            rice::Lyrics lyrics;
            ran=false;
            if(n>0){
                const auto pcmStart=mono.data()+skip;
                const auto l=stereo?left.data()+skip:pcmStart;
                const auto r=stereo?right.data()+skip:pcmStart;
                if(rice::trimLead(pcmStart,(int)n)<n && (!vad || vad->keep(l,r,(int)n))){
                    engine.process(pcmStart,(size_t)n,start,lyrics);
                    ran=true;
                }
            }
            riceCheck(!stop,"已取消");
            mono.erase(mono.begin(),mono.begin()+skip+n);
            if(stereo){
                left.erase(left.begin(),left.begin()+skip+n);
                right.erase(right.begin(),right.begin()+skip+n);
            }
            base=start+n;
            NSMutableArray *ends=[NSMutableArray arrayWithCapacity:lyrics.ends.size()];
            for(auto t:lyrics.ends) [ends addObject:@(t*10)];
            NSString *lrc=[NSString stringWithUTF8String:lyrics.text.c_str()];
            riceCheck(lrc!=nil,"字幕编码错误。");
            plan.mark(i);
            emit(@{@"window":@(i),@"total":@(plan.done.size()),@"lrc":lrc,
                   @"startMs":@(start/16),@"endMs":@((end+15)/16),@"ends":ends});
        }
    }
}
} // namespace

// Only the main queue mutates active. No Flutter calls run on the inference thread.
void TWKFRegister(FlutterViewController *controller) {
    static FlutterMethodChannel* channel;
    static std::atomic_bool stop{false};
    static std::atomic<int64_t> cursor{0};
    static NSString* active=nil;
    channel=[FlutterMethodChannel methodChannelWithName:@"io.github.xxxunlan.transwithkikoflu/rice" binaryMessenger:controller.binaryMessenger];
    [channel setMethodCallHandler:^(FlutterMethodCall *call,FlutterResult result){
        NSString *method=call.method;
        NSDictionary* args=call.arguments;
        if([method isEqualToString:@"status"]){
            result(@{@"ready":@(ready()),@"missing":@(missingPart())});return;
        }
        NSString *job=args[@"job"];
        if([method isEqualToString:@"cancel"]||[method isEqualToString:@"position"]){
            if([active isEqualToString:job]){
                if([method isEqualToString:@"cancel"]) stop=true;
                else cursor=[args[@"ms"] longLongValue];
            }
            result(nil);return;
        }
        BOOL importModel=[method isEqualToString:@"import"];
        if(!importModel&&![method isEqualToString:@"translate"]){result(FlutterMethodNotImplemented);return;}
        if(active||!job.length){result([FlutterError errorWithCode:@"busy" message:@"请等当前任务结束。" details:nil]);return;}
        active=[job copy]; stop=false; cursor=[args[@"ms"] longLongValue];
        Emit emit=^(NSDictionary* data){
            dispatch_async(dispatch_get_main_queue(),^{
                if([active isEqualToString:job]&&!stop)
                    [channel invokeMethod:@"update" arguments:@{@"job":job,@"data":data}];
            });
        };
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
            @autoreleasepool {
                NSString *error=nil;
                try {
                    if(importModel){
                        NSMutableArray<NSURL*>* urls=[NSMutableArray array];
                        for(NSString *path in args[@"paths"]) [urls addObject:[NSURL fileURLWithPath:path]];
                        installModel(urls,^(int pct,int part){emit(@{@"percent":@(pct),@"part":@(part)});});
                    }else{
                        translate([NSURL fileURLWithPath:args[@"path"]],args,stop,cursor,emit);
                    }
                }catch(const std::exception& ex){error=[NSString stringWithUTF8String:ex.what()]?:@"处理失败。";}
                catch(...){error=@"处理失败，可关闭 Metal 后重试。";}
                dispatch_async(dispatch_get_main_queue(),^{
                    active=nil;
                    if(stop)result([FlutterError errorWithCode:@"cancelled" message:@"已取消" details:nil]);
                    else if(error)result([FlutterError errorWithCode:@"rice" message:error details:nil]);
                    else result(@{@"ready":@(ready()),@"missing":@(missingPart())});
                });
            }
        });
    }];
}
