#import "RGProvider.h"
#import "RGPreferences.h"
#import "RGResolution.h"
#import "RGHook.h"
#import "RGLogger.h"
#import <CoreFoundation/CoreFoundation.h>

static NSString *const RGApplyNowNotification    = @"com.lcy.resolutionguard.applyNow";
static NSString *const RGRestoreNowNotification = @"com.lcy.resolutionguard.restoreNow";
static NSString *const RGRefreshCacheNotification = @"com.lcy.resolutionguard.refreshCache";

@interface RGProvider ()
@property (nonatomic, assign) BOOL guardStarted;
@end

@implementation RGProvider

+ (instancetype)sharedInstance {
    static RGProvider *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [self new]; });
    return instance;
}

- (void)startGuard {
    if (self.guardStarted) {
        RGLog(@"startGuard already started");
        return;
    }
    self.guardStarted = YES;

    RGLog(@"startGuard selection=%@ guardEnabled=%d",
          [RGPreferences selection], [RGPreferences guardEnabled]);

    // 面板触发通知。
    for (NSString *name in @[RGApplyNowNotification, RGRestoreNowNotification, RGRefreshCacheNotification]) {
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge const void *)self,
            RGGuardNotificationCallback,
            (__bridge CFStringRef)name,
            NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    }
}

#pragma mark - 立即动作（面板 / 通知触发）

- (void)applySelectedPreset {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        [RGHook refreshCache];

        if (![RGPreferences hasTargetSelected]) {
            // 选的是本机原生：还原配置，不写目标分辨率。
            [self restoreOriginal];
            return;
        }

        NSInteger h = [RGPreferences targetHeight];
        NSInteger w = [RGPreferences targetWidth];
        NSError *error = nil;
        BOOL ok = [RGResolution applyHeight:h width:w error:&error];
        RGLog(@"applySelectedPreset result=%d %ldx%ld error=%@",
              ok, (long)h, (long)w, error.localizedDescription ?: @"nil");
    });
}

- (void)restoreOriginal {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        [RGPreferences setSelection:RGSelectionOriginal];
        [RGHook refreshCache];
        NSError *error = nil;
        BOOL ok = [RGResolution restoreOriginalWithError:&error];
        RGLog(@"restoreOriginal result=%d error=%@", ok, error.localizedDescription ?: @"nil");
    });
}

#pragma mark - 通知回调

static void RGGuardNotificationCallback(CFNotificationCenterRef center, void *observer,
                                        CFStringRef name, const void *object,
                                        CFDictionaryRef userInfo) {
    RGProvider *provider = (__bridge RGProvider *)observer;
    NSString *note = (__bridge NSString *)name;
    if ([note isEqualToString:RGApplyNowNotification]) {
        [provider applySelectedPreset];
    } else if ([note isEqualToString:RGRestoreNowNotification]) {
        [provider restoreOriginal];
    } else if ([note isEqualToString:RGRefreshCacheNotification]) {
        [RGHook refreshCache];
    }
}

@end
