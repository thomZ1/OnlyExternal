#import "Displays.h"
#import <dlfcn.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#import <os/log.h>
#import <unistd.h>
@implementation Monitor
@end
@implementation Snapshot
@end

static BOOL requiresManualSwitch(NSString *name){
    if(!name.length) return YES;
    for(NSString *word in @[@"virtual",@"dummy",@"airplay",@"sidecar",@"虚拟",@"虛擬",@"随航",@"隨航"]){
        if([name localizedCaseInsensitiveContainsString:word]) return YES;
    }
    return NO;
}

static void identify(Snapshot *s, NSArray<Monitor *> *screens){
    NSMutableArray *ids=[NSMutableArray array], *keys=[NSMutableArray array];
    NSCountedSet *identities=[[NSCountedSet alloc] initWithArray:[screens valueForKey:@"key"]];
    for(Monitor *m in screens){
        // Identical display UUIDs cannot safely distinguish the two outputs.
        if([identities countForObject:m.key]>1){
            m.temporary=m.manualOnly=YES;
            m.key=[NSString stringWithFormat:@"ambiguous-%u",m.number];
        }
        [keys addObject:m.key];
        [ids addObject:[NSString stringWithFormat:@"%@-%u",m.key,m.number]];
    }
    s.screens=screens;
    s.identity=[[keys sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@","];
    s.signature=[[ids sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@","];
}

#ifdef SIMULATE
// A file shared with the real helper process stands in for panel power.
static NSString *fixture(void){return NSProcessInfo.processInfo.environment[@"OE_FIXTURE"];}
static NSString *powerPath(void){return [fixture() stringByAppendingString:@".power"];}
BOOL panelReady(ID panel){
    return ![[NSString stringWithContentsOfFile:powerPath() encoding:NSUTF8StringEncoding error:nil] isEqual:@"off"];
}
void wakePanel(void){}
BOOL available(void){return YES;}
static BOOL configurePanel(ID panel, BOOL on){
    return [(on?@"on":@"off") writeToFile:powerPath() atomically:YES encoding:NSUTF8StringEncoding error:nil];
}
BOOL outputReady(ID display){
    for(Monitor *m in snapshot().screens) if(m.number==display) return YES;
    return NO;
}
Snapshot *snapshot(void){
    Snapshot *s=[Snapshot new];
    s.panel=panelReady(1)?1:0;
    NSMutableArray *list=[NSMutableArray array];
    NSString *names=[NSString stringWithContentsOfFile:fixture() encoding:NSUTF8StringEncoding error:nil];
    s.valid=names!=nil && ![names isEqual:@"?"];
    for(NSString *item in [names componentsSeparatedByString:@","]){
        if(!item.length || !s.valid) continue;
        NSArray *parts=[item componentsSeparatedByString:@"#"];
        Monitor *m=[Monitor new];
        m.name=m.key=parts.firstObject;
        m.temporary=[m.key hasPrefix:@"temporary-"];
        m.manualOnly=m.temporary || requiresManualSwitch(m.name);
        m.number=parts.count>1?[parts.lastObject intValue]:2+(ID)[m.name characterAtIndex:0];
        [list addObject:m];
    }
    identify(s,list);
    return s;
}
#else
typedef CGError (*Configure)(CGDisplayConfigRef,ID,bool);
static Configure configure;
BOOL available(void){
    static dispatch_once_t once;
    dispatch_once(&once,^{
        void *sky=dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight",RTLD_LAZY);
        if(sky) configure=dlsym(sky,"CGSConfigureDisplayEnabled");
    });
    return configure!=NULL;
}

Snapshot *snapshot(void){
    ID ids[64]; uint32_t count=0;
    Snapshot *s=[Snapshot new];
    NSMutableArray *list=[NSMutableArray array];
    s.valid=CGGetOnlineDisplayList(64,ids,&count)==kCGErrorSuccess && count>0 && count<64;
    if(s.valid){
        NSArray *screens=NSScreen.screens;
        for(unsigned i=0;i<count;i++){
            ID d=ids[i];
            if(CGDisplayIsBuiltin(d)){s.panel=d;continue;}
            if(!CGDisplayIsActive(d) || CGDisplayMirrorsDisplay(d)) continue;
            if(CGDisplayIsAsleep(d)) s.sleepingOutput=YES;
            NSUInteger previous=list.count;
            for(NSScreen *screen in screens){
                if([screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue]!=d) continue;
                NSString *name=screen.localizedName;
                if(!name.length) continue;
                Monitor *m=[Monitor new]; m.number=d; m.name=name; m.manualOnly=requiresManualSwitch(name);
                CFUUIDRef uuid=CGDisplayCreateUUIDFromDisplayID(d);
                if(uuid){
                    m.key=CFBridgingRelease(CFUUIDCreateString(NULL,uuid));
                    CFRelease(uuid);
                }else{
                    m.temporary=m.manualOnly=YES;
                    m.key=[NSString stringWithFormat:@"temporary-%u",d];
                }
                if(m.manualOnly) m.key=[@"manual-output." stringByAppendingString:m.key];
                [list addObject:m];
                break;
            }
            if(previous==list.count) s.valid=NO;
        }
    }
    identify(s,list);
    return s;
}

BOOL outputReady(ID d){
    return CGDisplayIsOnline(d) && CGDisplayIsActive(d) && !CGDisplayIsBuiltin(d) &&
           !CGDisplayMirrorsDisplay(d);
}
BOOL panelReady(ID panel){
    if(!CGDisplayIsBuiltin(panel) || !CGDisplayIsOnline(panel)) return NO;
    ID source=CGDisplayMirrorsDisplay(panel);
    ID display=source?:panel;
    return CGDisplayIsOnline(display) && CGDisplayIsActive(display) && !CGDisplayIsAsleep(display);
}
void wakePanel(void){
    // A last-monitor unplug can leave the entire display system asleep.
    // One local activity event per recovery, never a continuous sleep blocker.
    IOPMAssertionID assertion=kIOPMNullAssertionID;
    IOReturn result=IOPMAssertionDeclareUserActivity(CFSTR("OnlyExternal monitor disconnected"),
        kIOPMUserActiveLocal,&assertion);
    os_log(OS_LOG_DEFAULT,"OnlyExternal wake request result=%d",result);
}

static BOOL configurePanel(ID panel, BOOL on){
    if(!panel || !available()) return NO;
    if(on && CGDisplayIsOnline(panel)){
        if(!CGDisplayIsBuiltin(panel)) return NO;
        if(panelReady(panel)) return YES;
    }
    CGDisplayConfigRef config=NULL;
    if(CGBeginDisplayConfiguration(&config)) return NO;
    if(configure(config,panel,on)){
        CGCancelDisplayConfiguration(config);
        return NO;
    }
    CGError result=CGCompleteDisplayConfiguration(config,kCGConfigureForSession);
    os_log(OS_LOG_DEFAULT,"OnlyExternal panel=%u enabled=%d commit=%d",panel,on,result);
    return result==kCGErrorSuccess;
}
#endif

BOOL disconnectPanel(Snapshot *expected){
    Snapshot *now=snapshot();
    if(!expected.valid || !now.valid || now.sleepingOutput || !now.panel || expected.panel!=now.panel ||
       !now.screens.count || ![now.signature isEqual:expected.signature]) return NO;
    return configurePanel(now.panel,NO);
}

BOOL restorePanel(ID panel){return configurePanel(panel,YES);}
