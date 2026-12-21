#import "Displays.h"

@interface Preferences : NSObject
@property(nonatomic,readonly) NSUserDefaults *defaults;
- (instancetype)initWithDefaults:(NSUserDefaults *)defaults;
- (BOOL)known:(Monitor *)monitor;
- (void)verify:(Monitor *)monitor;
- (BOOL)enabled:(Monitor *)monitor;
- (void)toggle:(Monitor *)monitor;
- (void)forget:(Monitor *)monitor;
- (Layout)layout:(Snapshot *)snapshot paused:(BOOL)paused;
@end
