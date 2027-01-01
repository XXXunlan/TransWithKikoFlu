#pragma once
namespace rice {
// NSProcessInfoThermalState: nominal, fair, serious, critical.
struct Policy {int threads, delayMs; bool pause;};
inline Policy policy(bool enabled,int state,bool between){
    if(!enabled) return {4,0,false};
    if(state>=3) return {2,0,true};
    if(state==2) return {2,between?2000:0,false};
    if(state==1) return {2,between?500:0,false};
    return {3,0,false};
}
}
