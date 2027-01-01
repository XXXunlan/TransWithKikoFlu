#include "../ios/Runner/Rice/WindowPlan.hpp"
#include <cassert>
int main(){
    using rice::WindowPlan;
    WindowPlan plan(3*WindowPlan::step+1);
    assert(plan.next(54000)==2);plan.mark(2);
    assert(plan.next(55000)==3);
    assert(plan.next(0)==0);plan.mark(0);
    assert(plan.next(150000)==3);plan.mark(3);
    assert(plan.next(54000)==1);plan.mark(1);plan.mark(1);
    assert(plan.completed==4 && plan.next(0)==4);
}
