#import "Preferences.h"

@protocol DisplayView <NSObject>
- (void)dismissTrial;
- (void)hideControls;
- (void)showTrial:(Monitor *)target seconds:(int)seconds;
- (void)refresh:(Snapshot *)snapshot;
@end

@interface DisplayController : NSObject
@property(nonatomic,readonly) Preferences *settings;
@property(nonatomic,readonly) BOOL paused, guardAlive, autoMode, hold, blocked, restoring;
@property(nonatomic,readonly) ID owned;
@property(nonatomic,readonly) NSUInteger checks;
- (instancetype)initWithSettings:(Preferences *)settings view:(id<DisplayView>)view;
- (NSString *)diagnostics:(Snapshot *)snapshot;
- (void)tick:(id)sender;
- (void)changed:(NSNotification *)notification;
- (void)power:(NSNotification *)notification;
- (void)restore;
- (void)cancel:(id)sender;
- (void)accept:(id)sender;
- (void)disable:(id)sender;
- (void)toggleAuto:(id)sender;
- (void)toggleScreen:(NSMenuItem *)sender;
- (void)forget:(id)sender;
- (void)hotkey:(UInt32)number;
@end
