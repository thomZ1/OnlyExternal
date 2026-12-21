#import "Displays.h"
#import <Carbon/Carbon.h>
#import <ServiceManagement/ServiceManagement.h>
#import <signal.h>
#import <unistd.h>

static NSUserDefaults *prefs;
static BOOL zh;
#define L(en,cn) (zh ? @cn : @en)
static BOOL known(Monitor *m){return !m.temporary && [prefs boolForKey:[@"verified2." stringByAppendingString:m.key]];}
static BOOL enabled(Monitor *m){return ![prefs boolForKey:[@"manual." stringByAppendingString:m.key]];}
static Layout layout(Snapshot *s, BOOL paused){
    Layout v={.panel=s.panel,.active=(unsigned)s.screens.count,.supported=available(),.paused=paused || !s.valid};
    for(Monitor *m in s.screens){
        if(m.manualOnly) v.manualOnly++;
        if(!known(m)) continue;
        v.trusted++;
        if(!m.manualOnly && enabled(m)) v.automatic++;
    }
    return v;
}

@interface Controller : NSObject<NSApplicationDelegate, NSMenuDelegate>
- (void)hotkey:(UInt32)number;
@end

static OSStatus keyHandler(EventHandlerCallRef next, EventRef event, void *ctx){
    EventHotKeyID key;
    if(GetEventParameter(event,kEventParamDirectObject,typeEventHotKeyID,NULL,sizeof(key),NULL,&key)!=noErr ||
       key.signature!='OEhk') return eventNotHandledErr;
    [(__bridge Controller *)ctx hotkey:key.id]; return noErr;
}

@implementation Controller {
    NSStatusItem *status;
    NSPanel *prompt;
    NSWindow *welcome;
    NSTextField *details,*hint;
    NSButton *tryButton,*restoreButton,*languageButton;
    NSTextField *countdown;
    NSTask *helper;
    NSPipe *channel;
    ID owned;
    BOOL sleeping,inactive,hold,blocked,restoring,wakeSent,manualVirtual;
    NSString *signature,*trialSignature,*heldIdentity,*temporarySession;
    Monitor *target;
    double stableSince;
    int stable;
    double deadline,settle;
    EventHotKeyRef keys[2];
    dispatch_source_t term;
    id activity;
}
- (BOOL)autoMode {return ![prefs boolForKey:@"manual"];}
- (BOOL)paused {return sleeping || inactive;}
- (BOOL)guardAlive {return helper.running;}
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
        if(target==m || (known(m) && (manualVirtual || !m.manualOnly)))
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
    [prompt orderOut:nil]; prompt=nil; deadline=0;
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
    else [prefs setBool:YES forKey:[@"verified2." stringByAppendingString:target.key]];
    deadline=0; [prompt orderOut:nil]; prompt=nil;
}
- (void)ask {
    prompt=[[NSPanel alloc] initWithContentRect:NSMakeRect(0,0,438,184)
        styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
    prompt.title=[@"OnlyExternal · " stringByAppendingString:target.name];
    prompt.movable=NO;
    prompt.releasedWhenClosed=NO; prompt.level=NSFloatingWindowLevel;
    NSTextField *title=[NSTextField labelWithString:L("Can you see this on your monitor?","能在外接显示器上看到这个窗口吗？")];
    title.font=[NSFont boldSystemFontOfSize:17]; title.frame=NSMakeRect(22,132,398,28);
    countdown=[NSTextField wrappingLabelWithString:@""];
    countdown.frame=NSMakeRect(22,68,394,56);
    NSButton *yes=[NSButton buttonWithTitle:L("Keep & remember","保持并记住") target:self action:@selector(accept:)];
    if(target.temporary) yes.title=L("Keep this time","仅本次保持");
    NSButton *no=[NSButton buttonWithTitle:L("Restore","恢复内屏") target:self action:@selector(cancel:)];
    no.keyEquivalent=@"\033"; no.frame=NSMakeRect(140,18,115,36);yes.frame=NSMakeRect(250,18,172,36);
    for(NSView *view in @[title,countdown,no,yes]) [prompt.contentView addSubview:view];
#ifndef INTEGRATION
    for(NSScreen *screen in NSScreen.screens){
        if([screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue]!=target.number) continue;
        NSRect area=screen.visibleFrame;
        [prompt setFrameOrigin:NSMakePoint(NSMidX(area)-NSWidth(prompt.frame)/2,
                                           NSMidY(area)-NSHeight(prompt.frame)/2)];
        [NSApp activateIgnoringOtherApps:YES]; [prompt makeKeyAndOrderFront:nil];
        return;
    }
    [self cancel:nil];
#endif
}
- (void)disable:(id)sender {
    Snapshot *s=snapshot(); Layout v=layout(s,self.paused);
    if(owned || self.guardAlive || !canSwitch(v)) return;
    if(!sender && (!v.automatic || ![signature isEqual:s.signature])) return;
    manualVirtual=sender!=nil && v.manualOnly>0;
    target=nil; deadline=0;
    if(sender){
        for(Monitor *m in s.screens){
            if(!known(m) && (!target || target.manualOnly)) target=m;
        }
        if(target){
            trialSignature=s.signature;
            deadline=NSProcessInfo.processInfo.systemUptime+15;
        }
    }
    if(![self startGuard:s]){deadline=0;blocked=YES;return;}
    activity=[NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep reason:@"Monitor external outputs"];
    [welcome orderOut:nil];
    owned=s.panel; blocked=hold=wakeSent=NO;
    if(!self.guardAlive || !disconnectPanel(s)){blocked=YES;[self restore];return;}
    settle=NSProcessInfo.processInfo.systemUptime+1.2;
}
- (void)tick:(id)sender {
    Snapshot *s=snapshot(); Layout v=layout(s,self.paused);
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
                    if(!prompt) [self ask];
                    countdown.stringValue=[NSString stringWithFormat:L("The built-in display will return in %d seconds. Confirm only if you can use the external desktop. Virtual displays stay manual.","%d 秒后将自动恢复内屏。确认外屏画面和操作正常后再点“保持并记住”。虚拟屏仅支持手动切换。"),(int)ceil(deadline-now)];
                }
            }
        }
    }else{
        v.blocked=blocked;
        if(stable<4) stable++;
        if(now-stableSince>=1.2 && shouldSwitch(v,self.autoMode,hold,stable)) [self disable:nil];
    }
    if(welcome.visible) [self updateWelcome];
    NSString *symbol=owned?@"display":@"laptopcomputer";
    if(![status.button.image.accessibilityDescription isEqual:symbol]){
        NSImage *img=[NSImage imageWithSystemSymbolName:symbol accessibilityDescription:symbol];
        status.button.image=img;
    }
    status.button.toolTip=owned?L("OnlyExternal · External only","OnlyExternal · 仅外接屏"):L("OnlyExternal · Standby","OnlyExternal · 待命");
}
- (void)updateWelcome {
    Snapshot *s=snapshot();Layout v=layout(s,self.paused);
    NSString *names=[[s.screens valueForKey:@"name"] componentsJoinedByString:@"  ·  "];
    details.stringValue=v.active?names:L("Connect a monitor to begin","请先连接外接显示器");
    hint.stringValue=owned?L("Your external display is active. Restore the built-in display here or from the OE menu.","正在使用外接屏。可在这里或菜单栏 OE 中恢复内屏。"):
        L("Test once and confirm within 15 seconds. Next time, verified monitors switch automatically. Use the OE menu for preferences.","首次试关后，请在 15 秒内确认。下次接入已确认的外屏时会自动关闭内屏。点击菜单栏 OE 可调整偏好。");
    if(v.active && v.active==v.trusted && !owned)
        hint.stringValue=L("Display verified. Use the OE menu to choose automatic switching for each monitor. Restore with ⌃⌥⌘ R.","外屏已确认。点击菜单栏 OE 可为每台显示器设置自动切换。按 ⌃⌥⌘ R 可恢复内屏。");
    if(v.manualOnly && !owned)
        hint.stringValue=L("Virtual displays support manual switching. Confirm the first trial within 15 seconds. Restore with ⌃⌥⌘ R.","虚拟屏支持手动关闭内屏。首次试关请在 15 秒内确认。按 ⌃⌥⌘ R 恢复内屏。");
    if(!v.supported) hint.stringValue=L("The display API is unavailable on this Mac.","当前系统不支持显示器切换。");
    tryButton.title=v.active>v.trusted?L("Try external only…","试用仅外接屏…"):L("Use external only","仅使用外接屏");
    if(v.manualOnly==v.active && v.active) tryButton.title=v.trusted<v.active?L("Try turning off…","试关内屏…"):L("Turn off built-in","关闭内屏");
    tryButton.enabled=canSwitch(v)&&!owned&&!self.guardAlive;
    restoreButton.title=L("Restore built-in","恢复内屏");
    restoreButton.enabled=owned!=0;
    languageButton.title=zh?@"English":@"简体中文";
}
- (void)showWelcome:(id)sender {
    if(prompt){[prompt makeKeyAndOrderFront:nil];return;}
    if(!welcome){
        welcome=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,462,222)
            styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
        welcome.title=@"OnlyExternal"; welcome.releasedWhenClosed=NO;
        NSImageView *icon=[NSImageView imageViewWithImage:[NSImage imageWithSystemSymbolName:@"display" accessibilityDescription:@"Display"]];
        icon.symbolConfiguration=[NSImageSymbolConfiguration configurationWithPointSize:32 weight:NSFontWeightMedium];
        icon.contentTintColor=NSColor.controlAccentColor;icon.frame=NSMakeRect(20,149,52,48);
        details=[NSTextField labelWithString:@""];
        details.font=[NSFont boldSystemFontOfSize:18]; details.frame=NSMakeRect(83,157,355,29);
        details.lineBreakMode=NSLineBreakByTruncatingTail;
        hint=[NSTextField wrappingLabelWithString:@""]; hint.frame=NSMakeRect(24,71,416,61);
        languageButton=[NSButton buttonWithTitle:@"" target:self action:@selector(language:)];
        languageButton.frame=NSMakeRect(16,21,97,36);
        restoreButton=[NSButton buttonWithTitle:@"" target:self action:@selector(cancel:)];
        restoreButton.frame=NSMakeRect(135,21,139,36);
        tryButton=[NSButton buttonWithTitle:@"" target:self action:@selector(disable:)];
        tryButton.frame=NSMakeRect(270,21,175,36);
        tryButton.bezelColor=NSColor.controlAccentColor;
        for(NSView *v in @[icon,details,hint,languageButton,restoreButton,tryButton]) [welcome.contentView addSubview:v];
    }
    [self updateWelcome];[welcome center];[NSApp activateIgnoringOtherApps:YES];[welcome makeKeyAndOrderFront:nil];
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)flag {
    [self showWelcome:nil];return NO;
}
- (void)toggleAuto:(id)sender {
    [prefs setBool:self.autoMode forKey:@"manual"];
    hold=blocked=NO;stable=0;
    if(!self.autoMode && !manualVirtual) [self restore];
}
- (void)toggleScreen:(NSMenuItem *)sender {
    Monitor *m=sender.representedObject;
    [prefs setBool:enabled(m) forKey:[@"manual." stringByAppendingString:m.key]];
    hold=blocked=NO;stable=0;
    if(owned && !layout(snapshot(),NO).automatic) [self restore];
}
- (void)forget:(id)sender {
    for(Monitor *m in snapshot().screens){
        for(NSString *prefix in @[@"manual.",@"verified.",@"verified2."]) [prefs removeObjectForKey:[prefix stringByAppendingString:m.key]];
    }
    [self cancel:nil];
}
- (void)hotkey:(UInt32)number {
    if(owned || number==2) [self cancel:nil];
    else [self disable:self];
}
- (void)login:(id)sender {
    SMAppService *service=SMAppService.mainAppService;
    if(service.status==SMAppServiceStatusRequiresApproval){[SMAppService openSystemSettingsLoginItems]; return;}
    NSError *error=nil;
    if(service.status==SMAppServiceStatusEnabled) [service unregisterAndReturnError:&error];
    else [service registerAndReturnError:&error];
    if(error) [[NSAlert alertWithError:error] runModal];
}
- (void)language:(NSMenuItem *)item {
    zh=!zh;[prefs setObject:zh?@"zh":@"en" forKey:@"language"];
}
- (void)quit:(id)sender {[NSApp terminate:nil];}
- (NSMenuItem *)add:(NSString *)name action:(SEL)action {
    NSMenuItem *item=[status.menu addItemWithTitle:name action:action keyEquivalent:@""];
    item.target=self; item.enabled=action!=NULL;return item;
}
- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    Snapshot *s=snapshot(); Layout v=layout(s,self.paused);
    NSString *state=restoring?L("Restoring…","正在恢复…"):owned?L("External only","仅外接屏"):s.panel?L("Built-in on","内屏已开启"):L("Built-in unavailable","内屏不可用");
    [self add:[@"OnlyExternal   ·   " stringByAppendingString:state] action:NULL];
    if(!v.supported) [self add:L("Unsupported macOS display API","系统显示接口不可用") action:NULL];
    else if(!v.active) [self add:L("Connect an active external monitor","请接入可用的外接屏") action:NULL];
    else if(blocked) [self add:L("Switch interrupted. Retry manually.","切换中断，请手动重试") action:NULL];
    else if(hold) [self add:L("Keeping both screens on for now","本次连接保持内屏开启") action:NULL];
    else if(v.trusted<v.active) [self add:L("Try external only to verify new displays","首次使用请试关内屏并确认") action:NULL];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *off=[self add:v.active>v.trusted?L("Try external only…","试用仅外接屏…"):L("Use external only","仅使用外接屏") action:@selector(disable:)];
    if(v.manualOnly==v.active && v.active) off.title=v.trusted<v.active?L("Try turning off built-in…","试关内屏…"):L("Turn off built-in display","关闭内屏");
    off.enabled=canSwitch(v)&&!owned&&!self.guardAlive;
    [self add:L("Restore built-in display","恢复内屏") action:@selector(cancel:)].enabled=owned!=0;
    [menu addItem:NSMenuItem.separatorItem];
    [self add:L("Auto-switch verified displays","自动切换已确认的外屏") action:@selector(toggleAuto:)].state=self.autoMode;
    for(Monitor *m in s.screens){
        if(m.manualOnly){
            [self add:[L("Manual · ","手动 · ") stringByAppendingString:m.name] action:NULL].indentationLevel=1;
            continue;
        }
        NSMenuItem *row=[self add:[L("Auto · ","自动 · ") stringByAppendingString:m.name] action:@selector(toggleScreen:)];
        row.representedObject=m;row.state=enabled(m); row.indentationLevel=1;
        row.toolTip=L("Allow this monitor to trigger automatic switching after verification.","确认后允许此显示器触发自动切换。");
    }
    [self add:L("Forget connected displays","忘记已连接的外屏") action:@selector(forget:)].enabled=v.trusted>0;
    [menu addItem:NSMenuItem.separatorItem];
    if(keys[0]) [self add:L("Toggle    ⌃⌥⌘ E","切换    ⌃⌥⌘ E") action:NULL];
    if(keys[1]) [self add:L("Restore    ⌃⌥⌘ R","恢复    ⌃⌥⌘ R") action:NULL];
    if(!keys[0] || !keys[1]) [self add:L("Shortcut unavailable · check conflicts","快捷键不可用，请检查冲突") action:NULL];
    SMAppServiceStatus login=SMAppService.mainAppService.status;
    [self add:login==SMAppServiceStatusRequiresApproval?L("Approve in Login Items…","前往登录项允许启动…"):L("Launch at login","登录时启动") action:@selector(login:)].state=login==SMAppServiceStatusEnabled;
    [self add:zh?@"English":@"简体中文" action:@selector(language:)];
    [menu addItem:NSMenuItem.separatorItem];
    [self add:L("Open controls…","打开控制窗口…") action:@selector(showWelcome:)];
    [self add:L("Restore and quit","恢复内屏并退出") action:@selector(quit:)];
}
- (void)power:(NSNotification *)n {
    if([n.name isEqual:NSWorkspaceWillSleepNotification]) sleeping=YES;
    if([n.name isEqual:NSWorkspaceDidWakeNotification]) sleeping=NO;
    if([n.name isEqual:NSWorkspaceSessionDidResignActiveNotification]) inactive=YES;
    if([n.name isEqual:NSWorkspaceSessionDidBecomeActiveNotification]) inactive=NO;
    stable=0; [self restore];
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
#ifdef INTEGRATION
    prefs=[[NSUserDefaults alloc] initWithSuiteName:NSProcessInfo.processInfo.globallyUniqueString];
#else
    prefs=NSUserDefaults.standardUserDefaults;
#endif
    NSString *language=[prefs stringForKey:@"language"]?:NSLocale.preferredLanguages.firstObject;
    zh=[language hasPrefix:@"zh"];
    status=[NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    status.menu=[NSMenu new];status.menu.autoenablesItems=NO;status.menu.delegate=self;
    status.button.title=@" OE";
#ifndef INTEGRATION
    InstallApplicationEventHandler(keyHandler,1,(&(EventTypeSpec){kEventClassKeyboard,kEventHotKeyPressed}),(__bridge void *)self,NULL);
    for(int i=0;i<2;i++){
        RegisterEventHotKey(i?kVK_ANSI_R:kVK_ANSI_E,controlKey|optionKey|cmdKey,
            (EventHotKeyID){'OEhk',i+1},GetApplicationEventTarget(),0,&keys[i]);
    }
    // App-directed keyboard events can bypass the global Carbon hotkey router.
    [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *key){
        NSEventModifierFlags mask=NSEventModifierFlagControl|NSEventModifierFlagOption|NSEventModifierFlagCommand;
        if((key.modifierFlags & (mask|NSEventModifierFlagShift))==mask &&
           (key.keyCode==kVK_ANSI_E || key.keyCode==kVK_ANSI_R)){
            if(!key.isARepeat) [self hotkey:key.keyCode==kVK_ANSI_E?1:2];
            return nil;
        }
        return key;
    }];
#else
    (void)keyHandler;
#endif
    for(NSString *name in @[NSWorkspaceWillSleepNotification,NSWorkspaceDidWakeNotification,
                            NSWorkspaceSessionDidResignActiveNotification,NSWorkspaceSessionDidBecomeActiveNotification]){
        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(power:) name:name object:nil];
    }
    signal(SIGPIPE,SIG_IGN);
    signal(SIGTERM,SIG_IGN);
    term=dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL,SIGTERM,0,dispatch_get_main_queue());
    dispatch_source_set_event_handler(term,^{[NSApp terminate:nil];});dispatch_resume(term);
    NSTimer *timer=[NSTimer timerWithTimeInterval:0.65 target:self selector:@selector(tick:) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
    [self tick:nil];
    [self menuNeedsUpdate:status.menu];
    if([NSBundle.mainBundle.bundleIdentifier isEqual:@"io.github.thomZ1.OnlyExternal"] && ![prefs boolForKey:@"welcomed"]){
        [self showWelcome:nil];
        [prefs setBool:YES forKey:@"welcomed"];
    }
}
- (void)applicationWillTerminate:(NSNotification *)n {[self restore];}
@end

int main(int argc, const char **argv){
    @autoreleasepool {
        if(argc>4 && !strcmp(argv[1],"--guard")){
            return watchdog((ID)atoi(argv[2]),atof(argv[3]),[NSProcessInfo.processInfo.arguments subarrayWithRange:NSMakeRange(4,argc-4)]);
        }
        if(argc==2 && !strcmp(argv[1],"--status")){
            Snapshot *s=snapshot();
            printf("API=%d panel=%u outputs=%lu\n",available(),s.panel,(unsigned long)s.screens.count);
            for(Monitor *m in s.screens) printf("%u %s main=%d\n",m.number,m.name.UTF8String,CGDisplayIsMain(m.number));
            return 0;
        }
        NSApplication *app=NSApplication.sharedApplication;
        __attribute__((objc_precise_lifetime)) Controller *controller=[Controller new];
        app.delegate=controller;
        [app run];
    }
    return 0;
}
