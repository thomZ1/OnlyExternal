#import "AppController.h"
#import <Carbon/Carbon.h>
#import <ServiceManagement/ServiceManagement.h>
#import <signal.h>
#define L(en,cn) (zh ? @cn : @en)

static OSStatus keyHandler(EventHandlerCallRef next, EventRef event, void *ctx){
    EventHotKeyID key;
    if(GetEventParameter(event,kEventParamDirectObject,typeEventHotKeyID,NULL,sizeof(key),NULL,&key)!=noErr ||
       key.signature!='OEhk') return eventNotHandledErr;
    [((__bridge AppController *)ctx).panel hotkey:key.id]; return noErr;
}

@implementation AppController {
    NSStatusItem *status;
    NSPanel *prompt;
    NSWindow *welcome;
    NSTextField *details,*hint;
    NSButton *tryButton,*restoreButton,*languageButton;
    NSTextField *countdown;
    EventHotKeyRef keys[2];
    dispatch_source_t term;
    NSUserDefaults *prefs;
    BOOL zh;
}
@synthesize status, prompt;

- (void)hideControls {[welcome orderOut:nil];}
- (void)dismissTrial {[prompt orderOut:nil]; prompt=nil;}
- (void)showTrial:(Monitor *)target seconds:(int)seconds {
    if(!prompt) [self ask:target];
    countdown.stringValue=[NSString stringWithFormat:L("Restoring in %d seconds. Confirm only if you can use this display. Other monitors will not be verified.","%d 秒后尝试恢复内屏。请确认此屏幕画面和操作正常。本次只确认这台显示器。"),seconds];
}
- (void)ask:(Monitor *)target {
    prompt=[[NSPanel alloc] initWithContentRect:NSMakeRect(0,0,438,184)
        styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
    prompt.title=[@"OnlyExternal · " stringByAppendingString:target.name];
    prompt.movable=NO;
    prompt.releasedWhenClosed=NO; prompt.level=NSFloatingWindowLevel;
    NSTextField *title=[NSTextField labelWithString:L("Can you see this on your monitor?","能在外接显示器上看到这个窗口吗？")];
    title.font=[NSFont boldSystemFontOfSize:17]; title.frame=NSMakeRect(22,132,398,28);
    countdown=[NSTextField wrappingLabelWithString:@""];
    countdown.frame=NSMakeRect(22,68,394,56);
    NSButton *yes=[NSButton buttonWithTitle:L("Keep & remember","保持并记住") target:_panel action:@selector(accept:)];
    if(target.temporary) yes.title=L("Keep this time","仅本次保持");
    NSButton *no=[NSButton buttonWithTitle:L("Restore","恢复内屏") target:_panel action:@selector(cancel:)];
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
    [_panel cancel:nil];
#endif
}
- (void)refresh:(Snapshot *)s {
    if(welcome.visible) [self updateWelcome:s];
    NSString *symbol=_panel.owned?@"display":@"laptopcomputer";
    if(![status.button.image.accessibilityDescription isEqual:symbol]){
        NSImage *img=[NSImage imageWithSystemSymbolName:symbol accessibilityDescription:symbol];
        status.button.image=img;
    }
    status.button.toolTip=_panel.owned?L("OnlyExternal · External only","OnlyExternal · 仅外接屏"):L("OnlyExternal · Standby","OnlyExternal · 待命");
}
- (void)updateWelcome:(Snapshot *)s {
    Layout v=[_panel.settings layout:s paused:_panel.paused];
    NSString *names=[[s.screens valueForKey:@"name"] componentsJoinedByString:@"  ·  "];
    details.stringValue=v.active?names:L("Connect a monitor to begin","请先连接外接显示器");
    hint.stringValue=_panel.owned?L("Your external display is active. Restore the built-in display here or from the OE menu.","正在使用外接屏。可在这里或菜单栏 OE 中恢复内屏。"):
        L("Test once and confirm within 15 seconds. Next time, verified monitors switch automatically. Use the OE menu for preferences.","首次试关后，请在 15 秒内确认。下次接入已确认的外屏时会自动关闭内屏。点击菜单栏 OE 可调整偏好。");
    if(v.active && v.active==v.trusted && !_panel.owned)
        hint.stringValue=L("Display verified. Use the OE menu to choose automatic switching for each monitor. Restore with ⌃⌥⌘ R.","外屏已确认。点击菜单栏 OE 可为每台显示器设置自动切换。按 ⌃⌥⌘ R 可恢复内屏。");
    if(v.manualOnly && !_panel.owned)
        hint.stringValue=L("Virtual displays support manual switching. Confirm the first trial within 15 seconds. Restore with ⌃⌥⌘ R.","虚拟屏支持手动关闭内屏。首次试关请在 15 秒内确认。按 ⌃⌥⌘ R 恢复内屏。");
    if(!s.valid || s.sleepingOutput)
        hint.stringValue=L("Waiting for an awake, stable display.","正在等待显示器唤醒并稳定连接。");
    if(!v.supported) hint.stringValue=L("The display API is unavailable on this Mac.","当前系统不支持显示器切换。");
    tryButton.title=v.active>v.trusted?L("Try external only…","试用仅外接屏…"):L("Use external only","仅使用外接屏");
    if(v.manualOnly==v.active && v.active) tryButton.title=v.trusted<v.active?L("Try turning off…","试关内屏…"):L("Turn off built-in","关闭内屏");
    tryButton.enabled=canSwitch(v)&&!_panel.owned&&!_panel.guardAlive;
    restoreButton.title=L("Restore built-in","恢复内屏");
    restoreButton.enabled=_panel.owned!=0;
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
        restoreButton=[NSButton buttonWithTitle:@"" target:_panel action:@selector(cancel:)];
        restoreButton.frame=NSMakeRect(135,21,139,36);
        tryButton=[NSButton buttonWithTitle:@"" target:_panel action:@selector(disable:)];
        tryButton.frame=NSMakeRect(270,21,175,36);
        tryButton.bezelColor=NSColor.controlAccentColor;
        for(NSView *v in @[icon,details,hint,languageButton,restoreButton,tryButton]) [welcome.contentView addSubview:v];
    }
    [self updateWelcome:snapshot()];[welcome center];[NSApp activateIgnoringOtherApps:YES];[welcome makeKeyAndOrderFront:nil];
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)flag {
    [self showWelcome:nil];return NO;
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
    if(welcome.visible) [self updateWelcome:snapshot()];
}
- (void)copyDiagnostics:(id)sender {
    NSPasteboard *pasteboard=NSPasteboard.generalPasteboard;
    [pasteboard clearContents];
    [pasteboard setString:[_panel diagnostics:snapshot()] forType:NSPasteboardTypeString];
}
- (void)quit:(id)sender {[NSApp terminate:nil];}
- (NSMenuItem *)add:(NSString *)name action:(SEL)action {
    NSMenuItem *item=[status.menu addItemWithTitle:name action:action keyEquivalent:@""];
    item.target=action && [_panel respondsToSelector:action]?(id)_panel:self; item.enabled=action!=NULL;return item;
}
- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    Snapshot *s=snapshot(); Layout v=[_panel.settings layout:s paused:_panel.paused];
    NSString *state=_panel.restoring?L("Restoring…","正在恢复…"):_panel.owned?L("External only","仅外接屏"):s.panel?L("Built-in on","内屏已开启"):L("Built-in unavailable","内屏不可用");
    [self add:[@"OnlyExternal   ·   " stringByAppendingString:state] action:NULL];
    if(!v.supported) [self add:L("Unsupported macOS display API","系统显示接口不可用") action:NULL];
    else if(!s.valid || s.sleepingOutput) [self add:L("Waiting for a usable display","正在等待可用的显示器") action:NULL];
    else if(!v.active) [self add:L("Connect an active external monitor","请接入可用的外接屏") action:NULL];
    else if(_panel.blocked) [self add:L("Switch interrupted. Retry manually.","切换中断，请手动重试") action:NULL];
    else if(_panel.hold) [self add:L("Keeping both screens on for now","本次连接保持内屏开启") action:NULL];
    else if(v.trusted<v.active) [self add:L("Try external only to verify new displays","首次使用请试关内屏并确认") action:NULL];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *off=[self add:v.active>v.trusted?L("Try external only…","试用仅外接屏…"):L("Use external only","仅使用外接屏") action:@selector(disable:)];
    if(v.manualOnly==v.active && v.active) off.title=v.trusted<v.active?L("Try turning off built-in…","试关内屏…"):L("Turn off built-in display","关闭内屏");
    off.enabled=canSwitch(v)&&!_panel.owned&&!_panel.guardAlive;
    [self add:L("Restore built-in display","恢复内屏") action:@selector(cancel:)].enabled=_panel.owned!=0;
    [menu addItem:NSMenuItem.separatorItem];
    [self add:L("Auto-switch verified displays","自动切换已确认的外屏") action:@selector(toggleAuto:)].state=_panel.autoMode;
    for(Monitor *m in s.screens){
        if(m.manualOnly){
            [self add:[L("Manual · ","手动 · ") stringByAppendingString:m.name] action:NULL].indentationLevel=1;
            continue;
        }
        NSMenuItem *row=[self add:[L("Auto · ","自动 · ") stringByAppendingString:m.name] action:@selector(toggleScreen:)];
        row.representedObject=m;row.state=[_panel.settings enabled:m]; row.indentationLevel=1;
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
    [self add:L("Copy diagnostics","复制诊断信息") action:@selector(copyDiagnostics:)];
    [self add:L("Restore and quit","恢复内屏并退出") action:@selector(quit:)];
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
#ifdef INTEGRATION
    prefs=[[NSUserDefaults alloc] initWithSuiteName:NSProcessInfo.processInfo.globallyUniqueString];
#else
    prefs=NSUserDefaults.standardUserDefaults;
#endif
    Preferences *settings=[[Preferences alloc] initWithDefaults:prefs];
    _panel=[[DisplayController alloc] initWithSettings:settings view:self];
    NSString *language=[prefs stringForKey:@"language"]?:NSLocale.preferredLanguages.firstObject;
    zh=[language hasPrefix:@"zh"];
    status=[NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    status.menu=[NSMenu new];status.menu.autoenablesItems=NO;status.menu.delegate=self;
    status.button.title=@" OE";
#ifdef INTEGRATION
    status.visible=NO;
#endif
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
            if(!key.isARepeat) [_panel hotkey:key.keyCode==kVK_ANSI_E?1:2];
            return nil;
        }
        return key;
    }];
#else
    (void)keyHandler;
#endif
    for(NSString *name in @[NSWorkspaceWillSleepNotification,NSWorkspaceDidWakeNotification,
                            NSWorkspaceSessionDidResignActiveNotification,NSWorkspaceSessionDidBecomeActiveNotification]){
        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:_panel selector:@selector(power:) name:name object:nil];
    }
    signal(SIGPIPE,SIG_IGN);
    signal(SIGTERM,SIG_IGN);
    term=dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL,SIGTERM,0,dispatch_get_main_queue());
    dispatch_source_set_event_handler(term,^{[NSApp terminate:nil];});dispatch_resume(term);
    [NSNotificationCenter.defaultCenter addObserver:_panel selector:@selector(changed:)
        name:NSApplicationDidChangeScreenParametersNotification object:nil];
    [_panel tick:nil];
    [self menuNeedsUpdate:status.menu];
    if([NSBundle.mainBundle.bundleIdentifier isEqual:@"io.github.thomZ1.OnlyExternal"] && ![prefs boolForKey:@"welcomed"]){
        [self showWelcome:nil];
        [prefs setBool:YES forKey:@"welcomed"];
    }
}
- (void)applicationWillTerminate:(NSNotification *)n {[_panel restore];}
@end
