#import <Cocoa/Cocoa.h>
#import "Policy.h"
typedef CGDirectDisplayID ID;
@interface Monitor : NSObject
@property ID number;
@property BOOL manualOnly;
@property(copy) NSString *name, *key;
@end
@interface Snapshot : NSObject
@property ID panel;
@property(copy) NSArray<Monitor *> *screens;
@property(copy) NSString *signature;
@end
Snapshot *snapshot(void);
BOOL available(void);
BOOL switchPanel(ID panel, BOOL on);
int watchdog(ID panel, NSArray<NSString *> *numbers);

BOOL panelReady(ID panel);
void wakePanel(void);
