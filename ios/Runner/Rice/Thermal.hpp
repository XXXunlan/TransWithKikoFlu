#pragma once
namespace rice {
// Keep inference off the interactive queue. Leave CPU capacity for Flutter,
// audio decoding and iOS even when automatic thermal throttling is disabled.
struct Policy {int threads, delayMs; bool pause;};
inline Policy policy(bool enabled,int state,bool between,bool ahead=false){
    if(enabled && state>=3) return {1,0,true};
    if(enabled && state==2) return {1,between?2000:0,false};
    if(!between) return {2,0,false};
    if(ahead) return {2,2000,false};
    if(enabled && state==1) return {2,700,false};
    return {2,200,false};
}
}
