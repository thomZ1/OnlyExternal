#import "Displays.h"
#import <poll.h>
#import <errno.h>
#import <unistd.h>

// The parent holds the write end. K confirms a trial. D means the parent
// already verified recovery. EOF at any other time includes a parent crash.
int watchdog(ID panel, double deadline, NSArray<NSString *> *numbers){
    struct pollfd input={STDIN_FILENO,POLLIN,0};
    BOOL unplugged=NO;
    while(1){
        @autoreleasepool {
            CFRunLoopRunInMode(kCFRunLoopDefaultMode,0.01,true);
            double left=deadline-NSProcessInfo.processInfo.systemUptime;
            if(deadline && left<=0) break;
            int wait=deadline?MIN(300,(int)ceil(left*1000)):300;
            int r=poll(&input,1,wait);
            if(r<0 && errno==EINTR) continue;
            if(r<0) break;
            if(r>0){
                char command;
                if(read(STDIN_FILENO,&command,1)!=1) break;
                if(command=='D') return 0;
                if(command!='K' || !deadline || NSProcessInfo.processInfo.systemUptime>=deadline) break;
                deadline=0;
            }
            BOOL live=NO;
            for(NSString *str in numbers){
                if(outputReady(str.intValue)){live=YES;break;}
            }
            if(!live){unplugged=YES;break;}
        }
    }
    if(unplugged) usleep(500000);
    for(int i=0;i<10;i++){
        if(panelReady(panel)) return 0;
        restorePanel(panel);
        if(i==1 && !panelReady(panel)) wakePanel();
        CFRunLoopRunInMode(kCFRunLoopDefaultMode,0.05,true);
        usleep(600000);
    }
    return panelReady(panel)?0:1;
}
