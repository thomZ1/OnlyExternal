// Separate executable. Only explicit hardware mode links the real setter.
#import "../Sources/AppController.h"
#import <unistd.h>
static AppController *appController;
static DisplayController *controller;
static Layout current(Snapshot *s){return [controller.settings layout:s paused:NO];}
static NSString *mode;
static int counter;
static void fixture(NSString *value){
#ifdef SIMULATE
    [value writeToFile:NSProcessInfo.processInfo.environment[@"OE_FIXTURE"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    if(controller) [NSNotificationCenter.defaultCenter postNotificationName:NSApplicationDidChangeScreenParametersNotification object:nil];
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
    printf("step=%d panel=%u outputs=%zu main=%u known=%u\n",counter,s.panel,s.screens.count,CGMainDisplayID(),current(s).trusted);
    NSStatusItem *bar=appController.status;
    [appController menuNeedsUpdate:bar.menu];
    CHECK(bar.menu.numberOfItems>=10);
    NSInteger item=[bar.menu indexOfItemWithTarget:controller andAction:@selector(disable:)];
    CHECK(item>=0 && [bar.menu itemAtIndex:item].enabled==(!off && s.valid && s.screens.count && !controller.paused && !controller.guardAlive));
#ifdef SIMULATE
    if([mode isEqual:@"trial-change"]){
        switch(counter){
            case 0: [controller disable:controller];break;
            case 1:
                CHECK(off && [appController.prompt.title hasSuffix:@" A"]);
                fixture(@"B"); [controller accept:nil];break;
            case 2:
                CHECK(!off && !current(s).trusted);
                fixture(@"A,B");CHECK(!current(snapshot()).trusted);
                puts("PASS changed trial");[NSApp terminate:nil];return;
        }
        counter++;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{step();});
        return;
    }
    if([mode isEqual:@"power"]){
        switch(counter){
            case 0:
                [controller.settings verify:s.screens.firstObject];
                [controller changed:nil];break;
            case 1:
                CHECK(off);
                [controller power:[NSNotification notificationWithName:NSWorkspaceWillSleepNotification object:nil]];break;
            case 2:
                CHECK(!off && controller.paused);
                [controller power:[NSNotification notificationWithName:NSWorkspaceDidWakeNotification object:nil]];break;
            case 3:
                CHECK(off); [controller cancel:nil];
                puts("PASS sleep and wake");[NSApp terminate:nil];return;
        }
        counter++;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{step();});
        return;
    }
    if([mode isEqual:@"reconnect"]){
        switch(counter){
            case 0: {
                [controller.settings.defaults setBool:YES forKey:@"verified.A"]; // pre-0.2 group trust
                CHECK(!current(s).trusted);
                fixture(@"Private Monitor#18,Private Monitor#22");
                Snapshot *twins=snapshot();
                CHECK(current(twins).manualOnly==2 && twins.screens.firstObject.temporary);
                NSString *report=[controller diagnostics:twins];
                CHECK([report containsString:@"outputs=2"] && ![report containsString:@"Private Monitor"]);
                twins.sleepingOutput=YES;
                CHECK(!canSwitch(current(twins)));
                fixture(@"B");
                CHECK(!disconnectPanel(s) && panelReady(1)); // stale decision
                fixture(@"?");
                CHECK(!canSwitch(current(snapshot())));
                fixture(@"A");
                [controller disable:controller];
                break;
            }
            case 1: CHECK(off); [controller accept:nil];[controller cancel:nil];break;
            case 2: CHECK(!off);fixture(@"?");[controller tick:nil];fixture(@"A#876");break;
            case 3: CHECK(!off);[controller disable:controller];break;
            case 4: CHECK(off);fixture(@"B");break;
            case 5: CHECK(!off && !current(s).trusted);puts("PASS reconnect");[NSApp terminate:nil];return;
        }
        counter++;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{step();});
        return;
    }
    if([mode isEqual:@"temporary"]){
        switch(counter){
            case 0: fixture(@"temporary-4"); [controller disable:controller];break;
            case 1: CHECK(off && appController.prompt);[controller accept:nil];break;
            case 2: CHECK(off && !current(s).trusted);[controller cancel:nil];break;
            case 3: CHECK(!off);[controller disable:controller];break;
            case 4: CHECK(off && appController.prompt);[controller cancel:nil];puts("PASS temporary");[NSApp terminate:nil];return;
        }
        counter++;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{step();});
        return;
    }
#endif
    if([mode isEqual:@"virtual"]){
        Layout v=current(s);
        CHECK(!v.automatic);
        switch(counter){
            case 0: CHECK(v.manualOnly==1 && canSwitch(v)); [controller hotkey:1]; break;
            case 1: CHECK(off && appController.prompt); [controller accept:nil];break;
            case 2: CHECK(off && v.trusted==1); [controller hotkey:2]; break;
            case 3: CHECK(!off); [controller hotkey:1]; break;
            case 4: CHECK(off && !appController.prompt); fixture(@""); break;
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
            CHECK([NSApp sendAction:@selector(disable:) to:controller from:[bar.menu itemAtIndex:item]]);
            break;
        case 1:
            CHECK(off && appController.prompt);
            if([mode isEqual:@"stall"]){
                sleep(15); // No run loop: the helper alone must restore the panel.
                CHECK(panelReady(1));puts("PASS stall");[NSApp terminate:nil];return;
            }
            if([mode isEqual:@"timeout"]){counter=9;break;}
            [controller accept:nil]; CHECK(!appController.prompt);
#ifdef SIMULATE
            CHECK(current(snapshot()).trusted==1);
#endif
            if([mode isEqual:@"confirmed"]){
                sleep(15);
                CHECK(!panelReady(1) && controller.guardAlive);
                [controller cancel:nil];puts("PASS confirmed");[NSApp terminate:nil];return;
            }
            if([mode isEqual:@"crash"]){puts("Simulating unexpected parent exit");_exit(0);}
            break;
        case 2:
            CHECK(off && current(s).trusted);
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
            CHECK(!off && !current(s).automatic); fixture(@"");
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
        if(argc>4 && !strcmp(argv[1],"--guard"))
            return watchdog(atoi(argv[2]),atof(argv[3]),[NSProcessInfo.processInfo.arguments subarrayWithRange:NSMakeRange(4,argc-4)]);
        if(argc!=2)return 2;
        mode=@(argv[1]);setbuf(stdout,NULL);
        if([mode isEqual:@"observe"]){
            ID panel=snapshot().panel;
            return panel && panelReady(panel)?0:1;
        }
        fixture([mode isEqual:@"virtual"] ? @"Remote 虚拟显示器" : @"A,B");
        Snapshot *s=snapshot();
        if(!s.panel || !s.screens.count) return 3;
        NSApplication *app=NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        appController=[AppController new];app.delegate=appController;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,300*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            controller=appController.panel;
            CHECK(controller);
            if([mode isEqual:@"idle"]){
                NSUInteger start=controller.checks;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,12*NSEC_PER_SEC),dispatch_get_main_queue(),^{
                    NSUInteger checks=controller.checks-start;
                    printf("Idle 12 seconds: %lu ticks\n",(unsigned long)checks);
                    CHECK(checks>0 && checks<8);[NSApp terminate:nil];
                });
                return;
            }
            step();
        });
        [app run];
    }
    return 0;
}
