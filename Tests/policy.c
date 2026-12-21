#include "../Sources/Policy.h"
#include <assert.h>
#include <stdio.h>

int main(void){
    Layout s={.panel=7,.supported=true};
    assert(!canSwitch(s));
    s.active=2;
    assert(canSwitch(s) && !shouldSwitch(s,true,false,3));
    s.trusted=2;
    assert(!shouldSwitch(s,true,false,3));
    s.automatic=1;
    assert(!shouldSwitch(s,true,false,2));
    assert(shouldSwitch(s,true,false,3));
    assert(!shouldSwitch(s,false,false,3));
    assert(!shouldSwitch(s,true,true,3));
    s.blocked=true;
    assert(!shouldSwitch(s,true,false,3));
    s.sleepingOutput=true;
    assert(!canSwitch(s));
    s.panel=0;
    assert(keepOff(s,false,true));
    s.panel=7;
    s.sleepingOutput=false;
    s.paused=true;
    assert(!canSwitch(s));
    s.paused=false; s.supported=false;
    assert(!canSwitch(s));
    s.supported=true; s.panel=0;
    assert(!canSwitch(s));
    assert(keepOff(s,false,true));
    assert(!keepOff(s,true,false));
    s.trusted=0;
    assert(!keepOff(s,false,true));
    assert(keepOff(s,true,true));
    s.active=0;
    assert(!keepOff(s,true,true));
    puts("Policy checks passed");
}
