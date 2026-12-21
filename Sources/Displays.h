#import <Cocoa/Cocoa.h>
#import "Policy.h"
typedef CGDirectDisplayID ID;
@interface Monitor : NSObject
@property ID number;
@property BOOL manualOnly, temporary;
@property(copy) NSString *name, *key;
@end
@interface Snapshot : NSObject
@property ID panel;
@property BOOL valid, sleepingOutput;
@property(copy) NSArray<Monitor *> *screens;
// Identity survives a dock renumbering. Signature also pins live display IDs.
@property(copy) NSString *identity, *signature;
@end
Snapshot *snapshot(void);
BOOL available(void);
BOOL disconnectPanel(Snapshot *expected);
BOOL restorePanel(ID panel);
BOOL panelReady(ID panel);
BOOL outputReady(ID display);
void wakePanel(void);
int watchdog(ID panel, double deadline, NSArray<NSString *> *numbers);
