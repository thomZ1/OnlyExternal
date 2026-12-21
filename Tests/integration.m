// Separate test executable. Hardware mode changes the display for this session.
#define main productMain
#import "../Sources/main.m"
#undef main
#import <unistd.h>
static Controller *controller;
static NSString *mode;
static int counter;
static void fixture(NSString *value){
#ifdef SIMULATE
    [value writeToFile:NSProcessInfo.processInfo.environment[@"OE_FIXTURE"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
#endif
}
static void fail(int line){
    fprintf(stderr,"FAIL step %d at line %d\n",counter,line);
    [controller restore];exit(1);
}
#define CHECK(e) do {if(!(e))fail(__LINE__);}while(0)
static void step(void){
    Snapshot *s=snapshot();
    BOOL off=!s.panel;
    printf("step=%d panel=%u outputs=%zu main=%u known=%u\n",counter,s.panel,s.screens.count,CGMainDisplayID(),layout(s,NO).trusted);
    NSStatusItem *bar=[controller valueForKey:@"status"];
    [controller menuNeedsUpdate:bar.menu];
    CHECK(bar.menu.numberOfItems>=10);
    if([mode isEqual:@"virtual"]){
        Layout v=layout(s,NO);
        CHECK(!v.automatic);
        switch(counter){
            case 0: CHECK(v.manualOnly==1 && canSwitch(v)); [controller hotkey:1]; break;
            case 1: CHECK(off && [controller valueForKey:@"prompt"]); [controller accept:nil];break;
            case 2: CHECK(off && v.trusted==1); [controller hotkey:2]; break;
            case 3: CHECK(!off); [controller hotkey:1]; break;
            case 4: CHECK(off && ![controller valueForKey:@"prompt"]); fixture(@""); break;
            case 5: CHECK(!off && !canSwitch(v)); fixture(@"Remote 虚拟显示器"); break;
            case 6: CHECK(!off && v.trusted==1 && canSwitch(v)); fixture(@"Desk,Remote 虚拟显示器"); break;
            case 7: CHECK(!off && v.manualOnly==1 && v.active==2);puts("PASS");[NSApp terminate:nil];return;
        }
        counter++;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{step();});
        return;
    }
    switch(counter){
        case 0:
            CHECK(!off && s.screens.count);
            [controller disable:controller]; break;
        case 1:
            CHECK(off && [controller valueForKey:@"prompt"]);
            if([mode isEqual:@"timeout"]){counter=9;break;}
            [controller accept:nil]; CHECK(![controller valueForKey:@"prompt"]);
            if([mode isEqual:@"crash"]){puts("Simulating unexpected parent exit");_exit(0);}
            break;
        case 2:
            CHECK(off && layout(s,NO).trusted);
            [controller hotkey:2];break;
        case 3:
            CHECK(!off); [controller hotkey:1];break;
        case 4:
            CHECK(off); [controller toggleAuto:nil];break;
        case 5:
            CHECK(!off); [controller toggleAuto:nil];break;
        case 6:
            CHECK(off);
#ifdef SIMULATE
            fixture(@"B");
#else
            CHECK(CGDisplayIsMain(s.screens.firstObject.number));
            [controller power:[NSNotification notificationWithName:NSWorkspaceWillSleepNotification object:nil]];
#endif
            break;
        case 7:
#ifdef SIMULATE
            CHECK(off); fixture(@"");
#else
            CHECK(!off);
            [controller power:[NSNotification notificationWithName:NSWorkspaceDidWakeNotification object:nil]];
#endif
            break;
        case 8:
#ifdef SIMULATE
            CHECK(!off);fixture(@"B,A");
#else
            CHECK(off); [controller cancel:nil];
#endif
            break;
        case 9:
#ifdef SIMULATE
            CHECK(off);[controller cancel:nil];
#else
            CHECK(!off);
#endif
            break;
        case 10: CHECK(!off); puts("PASS"); [NSApp terminate:nil]; return;
    }
    counter++;
    int interval=counter==10 && [mode isEqual:@"timeout"]?15:3;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,interval*NSEC_PER_SEC),dispatch_get_main_queue(),^{step();});
}
int main(int argc,const char **argv){
    @autoreleasepool {
        if(argc>3 && !strcmp(argv[1],"--guard"))return productMain(argc,argv);
        if(argc!=2)return 2;
        mode=@(argv[1]);setbuf(stdout,NULL);
        fixture([mode isEqual:@"virtual"] ? @"Remote 虚拟显示器" : @"A,B");
        Snapshot *s=snapshot();
        if(!s.panel || !s.screens.count) return 3;
        NSApplication *app=NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        controller=[Controller new];app.delegate=controller;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,300*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            prefs=[[NSUserDefaults alloc] initWithSuiteName:@"OnlyExternalIntegration"];
            [prefs removePersistentDomainForName:@"OnlyExternalIntegration"];
            step();
        });
        [app run];
    }
    return 0;
}
