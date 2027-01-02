#include "../ios/Runner/Rice/WindowPlan.hpp"
#include "../ios/Runner/Rice/Thermal.hpp"
#include <cassert>
#include <iostream>
using namespace rice;
int main(){
    WindowPlan plan(3*WindowPlan::step+1);
    assert(plan.next(54000)==2);plan.mark(2);
    assert(plan.next(55000)==3);
    assert(plan.next(0)==0);plan.mark(0);
    assert(plan.next(150000)==3);plan.mark(3);
    assert(plan.next(54000)==1);plan.mark(1);plan.mark(1);
    assert(plan.completed==4 && plan.next(0)==4);

    // Same edge with a sequential read and a seek to the right window.
    WindowPlan first(55*rate),seek(55*rate);
    std::vector<float> audio(55*rate,.1f);
    std::fill(audio.begin()+24*rate,audio.begin()+25*rate,0);
    first.resolve(1,audio,0);
    auto from=seek.readStart(1);
    seek.resolve(1,{audio.begin()+from,audio.begin()+seek.readEnd(1)},from);
    assert(first.edges[1]==seek.edges[1]);
    assert(first.edges[1]>24*rate && first.edges[1]<25*rate);
    assert(first.next(24999)==1 && first.next(24000)==0);
    first.resolve(2,audio,0);
    assert(first.edges[2]==52*rate);
    assert(first.readEnd(0)==first.readStart(1));
    assert(first.readEnd(1)==first.readStart(2));
    WindowPlan tiny(26*rate+1);
    tiny.resolve(1,audio,0);
    assert(tiny.edges[2]-tiny.edges[1]>=rate);
    assert(tiny.next(26000)==1);
    assert(WindowPlan(0).next(0)==0);

    std::vector<float> samples(12*rate,0);
    assert(trimLead(samples.data(),samples.size())==12*rate);
    std::fill(samples.begin()+8*rate,samples.begin()+9*rate,.01f);
    const int trim=trimLead(samples.data(),samples.size());
    assert(trim==725*tick);
    Timing t(samples.data()+trim,samples.size()-trim);
    auto cue=t.refine(0,320);
    assert(trim/tick+cue.start==790 && trim/tick+cue.end==916);
    assert(t.refine(200,300).start==-1);
    assert(t.refine(490,550).start==-1);
    auto soft=std::vector<float>(2*rate,.0002f);
    assert(Timing(soft.data(),soft.size()).refine(0,180).start==0);
    assert(policy(false,0,false).threads<=2 && policy(true,0,true).threads<=2);
    assert(policy(true,2,true).threads==1 && policy(true,3,false).pause);
    assert(policy(true,0,true,true).delayMs>policy(true,0,true,false).delayMs);
    std::cout<<"Window edges, alignment, silence, thermal policy OK\n";
}
