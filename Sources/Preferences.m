#import "Preferences.h"

// 0.1.x wrote a group of verified.* records on a single confirmation.
// There is no reliable migration from those records to per-output trust.
static NSString *const verificationKey=@"verified2.";

@implementation Preferences
- (instancetype)initWithDefaults:(NSUserDefaults *)defaults {
    if((self=[super init])) _defaults=defaults;
    return self;
}
- (BOOL)known:(Monitor *)m {
    return !m.temporary && [_defaults boolForKey:[verificationKey stringByAppendingString:m.key]];
}
- (void)verify:(Monitor *)m {
    if(!m.temporary) [_defaults setBool:YES forKey:[verificationKey stringByAppendingString:m.key]];
}
- (BOOL)enabled:(Monitor *)m {
    return ![_defaults boolForKey:[@"manual." stringByAppendingString:m.key]];
}
- (void)toggle:(Monitor *)m {
    [_defaults setBool:[self enabled:m] forKey:[@"manual." stringByAppendingString:m.key]];
}
- (void)forget:(Monitor *)m {
    for(NSString *prefix in @[@"manual.",@"verified.",verificationKey])
        [_defaults removeObjectForKey:[prefix stringByAppendingString:m.key]];
}
- (Layout)layout:(Snapshot *)s paused:(BOOL)paused {
    Layout v={.panel=s.panel,.active=(unsigned)s.screens.count,.supported=available(),.paused=paused || !s.valid,
              .sleepingOutput=s.sleepingOutput};
    for(Monitor *m in s.screens){
        if(m.manualOnly) v.manualOnly++;
        if(![self known:m]) continue;
        v.trusted++;
        if(!m.manualOnly && [self enabled:m]) v.automatic++;
    }
    return v;
}
@end
