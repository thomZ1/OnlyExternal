#import "DisplayController.h"
#import <unistd.h>

@implementation DisplayController {
    __weak id<DisplayView> view;
    NSTimer *timer;
    NSTask *helper;
    NSPipe *channel;
    ID owned;
    BOOL sleeping,inactive,hold,blocked,restoring,wakeSent,manualVirtual;
    NSString *signature,*trialSignature,*heldIdentity,*temporarySession;
    Monitor *target;
    double stableSince;
    int stable;
    double deadline,settle;
    id activity;
}
@synthesize owned, hold, blocked, restoring;

- (instancetype)initWithSettings:(Preferences *)settings view:(id<DisplayView>)delegate {
    if((self=[super init])){
        _settings=settings;
        view=delegate;
    }
    return self;
}

// Replace only a later timer. Bursts of configuration notifications must
// never postpone a recovery check that is already due.
- (void)schedule:(double)delay {
    if(timer.valid && timer.fireDate.timeIntervalSinceNow<=delay) return;
    [timer invalidate];
    timer=[NSTimer timerWithTimeInterval:delay target:self selector:@selector(tick:) userInfo:nil repeats:NO];
    timer.tolerance=delay>=5?1:0.03;
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
}
- (void)changed:(NSNotification *)notification {
    [self schedule:0.08];
}
- (BOOL)autoMode {return ![_settings.defaults boolForKey:@"manual"];}
- (BOOL)paused {return sleeping || inactive;}
- (BOOL)guardAlive {return helper.running;}
// Deliberate allowlist. Monitor names and system IDs can identify a user.
- (NSString *)diagnostics:(Snapshot *)s {
    Layout v=[_settings layout:s paused:self.paused];
    NSString *version=[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"]?:@"test";
    NSOperatingSystemVersion os=NSProcessInfo.processInfo.operatingSystemVersion;
    return [NSString stringWithFormat:
        @"OnlyExternal %@ | macOS %ld.%ld.%ld\n"
         "panelOnline=%d outputs=%u verified=%u manualOnly=%u autoEligible=%u\n"
         "auto=%d paused=%d hold=%d blocked=%d restoring=%d guard=%d trial=%d",
        version,(long)os.majorVersion,(long)os.minorVersion,(long)os.patchVersion,
        s.panel!=0,v.active,v.trusted,v.manualOnly,v.automatic,
        self.autoMode,v.paused,hold,blocked,restoring,self.guardAlive,deadline>0];
}
- (BOOL)sendGuard:(char)command {
    if(!channel) return NO;
    int fd=channel.fileHandleForWriting.fileDescriptor;
    ssize_t n;
    do {n=write(fd,&command,1);} while(n<0 && errno==EINTR);
    return n==1;
}
- (BOOL)startGuard:(Snapshot *)s {
    channel=[NSPipe pipe];
    NSMutableArray *args=[NSMutableArray arrayWithObjects:@"--guard",@(s.panel).stringValue,@(deadline).stringValue,nil];
    for(Monitor *m in s.screens){
        if(target==m || ([_settings known:m] && (manualVirtual || !m.manualOnly)))
            [args addObject:@(m.number).stringValue];
    }
    if(args.count==3){channel=nil;return NO;}
    helper=[NSTask new];
    helper.executableURL=NSBundle.mainBundle.executableURL;
    helper.arguments=args;
    helper.standardInput=channel;
    if(![helper launchAndReturnError:nil]){channel=nil;return NO;}
    return YES;
}
- (void)finish {
    [self sendGuard:'D'];
    [channel.fileHandleForWriting closeAndReturnError:nil];
    target=nil; temporarySession=nil; trialSignature=nil;
    channel=nil; owned=0; restoring=NO; stable=0;
    if(activity){[NSProcessInfo.processInfo endActivity:activity];activity=nil;}
}
- (void)restore {
    [view dismissTrial]; deadline=0;
    if(!owned) return;
    restoring=YES;
    if(!restorePanel(owned)) blocked=YES;
    Snapshot *after=snapshot();
    if(after.panel && panelReady(after.panel)) [self finish];
}
- (void)cancel:(id)sender {
    heldIdentity=snapshot().identity;
    hold=YES; [self restore];
}
- (void)accept:(id)sender {
    Snapshot *s=snapshot();
    if(!owned || !deadline || NSProcessInfo.processInfo.systemUptime>=deadline ||
       !target || !s.valid || s.panel || ![s.signature isEqual:trialSignature] ||
       !self.guardAlive || ![self sendGuard:'K']){
        [self cancel:nil];return;
    }
    if(target.temporary) temporarySession=s.signature;
    else [_settings verify:target];
    deadline=0; [view dismissTrial];
}
- (void)disable:(id)sender {
    Snapshot *s=snapshot(); Layout v=[_settings layout:s paused:self.paused];
    if(owned || self.guardAlive || !canSwitch(v)) return;
    if(!sender && (!v.automatic || ![signature isEqual:s.signature])) return;
    manualVirtual=sender!=nil && v.manualOnly>0;
    target=nil; deadline=0;
    if(sender){
        for(Monitor *m in s.screens){
            if(![_settings known:m] && (!target || target.manualOnly)) target=m;
        }
        if(target){
            trialSignature=s.signature;
            deadline=NSProcessInfo.processInfo.systemUptime+15;
        }
    }
    if(![self startGuard:s]){deadline=0;blocked=YES;return;}
    activity=[NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep reason:@"Monitor external outputs"];
    [view hideControls];
    [self schedule:0.12];
    owned=s.panel; blocked=hold=wakeSent=NO;
    if(!self.guardAlive || (deadline && NSProcessInfo.processInfo.systemUptime>=deadline) || !disconnectPanel(s)){blocked=YES;[self restore];return;}
    settle=NSProcessInfo.processInfo.systemUptime+1.2;
}
- (void)tick:(id)sender {
    [timer invalidate];
    _checks++;
    Snapshot *s=snapshot(); Layout v=[_settings layout:s paused:self.paused];
    double now=NSProcessInfo.processInfo.systemUptime;
    if(!s.valid || ![signature isEqual:s.signature]){
        signature=s.valid?s.signature:nil;
        stable=0; stableSince=now;
    }
    if(!owned && s.valid && now-stableSince>=1.2){
        if(hold && ![heldIdentity isEqual:s.identity]) hold=NO;
        if(!v.active) blocked=NO;
    }
    if(owned){
        if(restoring || self.paused || !self.guardAlive || !v.active || !s.valid){
            if(!s.valid && !restoring) blocked=YES;
            if(!self.guardAlive && v.active && !restoring) blocked=YES;
            BOOL unplugged=!v.active && !self.paused && !wakeSent;
            [self restore];
            if(unplugged){
                wakeSent=YES;
                wakePanel();
            }
        }else if(now>=settle){
            BOOL temporary=[temporarySession isEqual:s.signature];
            if((!manualVirtual && v.manualOnly && !v.automatic) || !keepOff(v,deadline>0 || temporary,self.guardAlive)){
                blocked=YES; [self restore];
            }else if(deadline>0){
                if(now>=deadline || ![s.signature isEqual:trialSignature]) [self cancel:nil];
                else {
                    [view showTrial:target seconds:(int)ceil(deadline-now)];
                }
            }
        }
    }else{
        v.blocked=blocked;
        if(stable<4) stable++;
        if(now-stableSince>=1.2 && shouldSwitch(v,self.autoMode,hold,stable)) [self disable:nil];
    }
    [view refresh:s];
    // Keep the short safety interval while controlling the panel. Stable,
    // idle systems only need a fallback in case AppKit drops a notification.
    BOOL settling=stable<3 || now-stableSince<1.2;
    [self schedule:(owned || (s.valid && settling))?0.65:10.0];
}
- (void)toggleAuto:(id)sender {
    [_settings.defaults setBool:self.autoMode forKey:@"manual"];
    hold=blocked=NO;stable=0; [self schedule:0.08];
    if(!self.autoMode && !manualVirtual) [self restore];
}
- (void)toggleScreen:(NSMenuItem *)sender {
    Monitor *m=sender.representedObject;
    [_settings toggle:m];
    hold=blocked=NO;stable=0; [self schedule:0.08];
    if(owned && ![_settings layout:snapshot() paused:NO].automatic) [self restore];
}
- (void)forget:(id)sender {
    for(Monitor *m in snapshot().screens){
        [_settings forget:m];
    }
    [self cancel:nil];
}
- (void)hotkey:(UInt32)number {
    if(owned || number==2) [self cancel:nil];
    else [self disable:self];
}
- (void)power:(NSNotification *)n {
    if([n.name isEqual:NSWorkspaceWillSleepNotification]) sleeping=YES;
    if([n.name isEqual:NSWorkspaceDidWakeNotification]) sleeping=NO;
    if([n.name isEqual:NSWorkspaceSessionDidResignActiveNotification]) inactive=YES;
    if([n.name isEqual:NSWorkspaceSessionDidBecomeActiveNotification]) inactive=NO;
    stable=0; [self restore]; [self schedule:0.08];
}
@end
