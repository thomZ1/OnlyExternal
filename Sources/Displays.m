#import "Displays.h"
#import <dlfcn.h>
#import <poll.h>
#import <errno.h>
#import <unistd.h>
@implementation Monitor
@end
@implementation Snapshot
@end

#ifdef SIMULATE
// Test builds never load SkyLight or touch real displays.
static BOOL visible=YES;
BOOL available(void){ return YES; }
BOOL switchPanel(ID panel, BOOL on){ visible=on; return YES; }
int watchdog(ID panel, NSArray *numbers){return 1;}
Snapshot *snapshot(void){
    Snapshot *s=[Snapshot new];
    s.panel=visible?1:0;
    NSMutableArray *list=[NSMutableArray array];
    NSString *path=NSProcessInfo.processInfo.environment[@"OE_FIXTURE"];
    NSString *names=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    for(NSString *name in [names componentsSeparatedByString:@","]){
        if(!name.length) continue;
        Monitor *m=[Monitor new]; m.name=m.key=name; m.number=2+(ID)list.count;
        [list addObject:m];
    }
    s.screens=list; s.signature=names?:@"";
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

static BOOL excluded(NSString *name){
    if(!name.length) return YES;
    for(NSString *word in @[@"virtual",@"dummy",@"airplay",@"sidecar",@"虚拟",@"虛擬",@"随航",@"隨航"]){
        if([name localizedCaseInsensitiveContainsString:word]) return YES;
    }
    return NO;
}

Snapshot *snapshot(void){
    ID ids[64]; uint32_t count=0;
    Snapshot *s=[Snapshot new];
    NSMutableArray *list=[NSMutableArray array], *identity=[NSMutableArray array];
    if(!CGGetOnlineDisplayList(64,ids,&count)){
        for(unsigned i=0;i<count;i++){
            ID d=ids[i];
            if(CGDisplayIsBuiltin(d)){s.panel=d;continue;}
            if(!CGDisplayIsActive(d) || CGDisplayMirrorsDisplay(d)) continue;
            for(NSScreen *screen in NSScreen.screens){
                if([screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue]!=d) continue;
                NSString *name=screen.localizedName;
                if(excluded(name)) continue;
                Monitor *m=[Monitor new]; m.number=d; m.name=name;
                CFUUIDRef uuid=CGDisplayCreateUUIDFromDisplayID(d);
                if(!uuid) continue;
                m.key=CFBridgingRelease(CFUUIDCreateString(NULL,uuid));
                CFRelease(uuid);
                [list addObject:m];
                [identity addObject:[NSString stringWithFormat:@"%@-%u",m.key,d]];
            }
        }
    }
    s.screens=list;
    s.signature=[[identity sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@","];
    return s;
}

BOOL switchPanel(ID panel, BOOL on){
    if(!panel || !available()) return NO;
    if(!on){
        Snapshot *now=snapshot();
        if(now.panel!=panel || !now.screens.count) return NO;
    } else if(CGDisplayIsOnline(panel)){
        return CGDisplayIsBuiltin(panel);
    }
    CGDisplayConfigRef config=NULL;
    if(CGBeginDisplayConfiguration(&config)) return NO;
    if(configure(config,panel,on)){
        CGCancelDisplayConfiguration(config);
        return NO;
    }
    return CGCompleteDisplayConfiguration(config,kCGConfigureForSession)==kCGErrorSuccess;
}

// The parent owns the write end. EOF also covers crashes and forced quits.
// A loss of every initially usable output is grounds to recover immediately.
int watchdog(ID panel, NSArray<NSString *> *numbers){
    struct pollfd input={STDIN_FILENO,POLLIN,0};
    while(1){
        int r=poll(&input,1,500);
        if(r<0 && errno==EINTR) continue;
        if(r!=0) break;
        BOOL live=NO;
        for(NSString *str in numbers){
            ID d=(ID)str.integerValue;
            if(CGDisplayIsOnline(d) && CGDisplayIsActive(d) && !CGDisplayIsBuiltin(d)) live=YES;
        }
        if(!live) break;
    }
    for(int i=0;i<8;i++){
        if(CGDisplayIsOnline(panel)) return CGDisplayIsBuiltin(panel)?0:1;
        switchPanel(panel,YES); sleep(1);
    }
    return CGDisplayIsOnline(panel)?0:1;
}
#endif
