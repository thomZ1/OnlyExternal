#import "DisplayController.h"

@interface AppController : NSObject<NSApplicationDelegate, NSMenuDelegate, DisplayView>
@property(nonatomic,readonly) DisplayController *panel;
@property(nonatomic,readonly) NSPanel *prompt;
@property(nonatomic,readonly) NSStatusItem *status;
- (void)showWelcome:(id)sender;
@end
