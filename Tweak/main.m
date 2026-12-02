#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import "RGProvider.h"
#import "RGHook.h"
#import "RGLogger.h"

__attribute__((constructor)) static void ResolutionGuardInit(void) {
    RGLogReset();
    RGLog(@"ResolutionGuard v%@ constructor entered", RG_VERSION);
    // 放到后台全局队列初始化，避开 dyld 注入早期的时序竞争。
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
            RGLog(@"init block bundle=%@", bundleID ?: @"nil");

            // 安装取值链路 hook（常驻守护）。
            [RGHook install];

            // 注册面板通知（立即生效 / 还原原生）。
            [[RGProvider sharedInstance] startGuard];
        }
    });
}
