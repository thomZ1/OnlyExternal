#import "AppController.h"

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
        __attribute__((objc_precise_lifetime)) AppController *controller=[AppController new];
        app.delegate=controller;
        [app run];
    }
    return 0;
}
