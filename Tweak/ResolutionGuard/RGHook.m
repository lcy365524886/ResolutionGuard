#import "RGHook.h"
#import "RGPreferences.h"
#import "RGLogger.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dlfcn.h>

// MSHookFunction 由运行时注入器（ellekit / Substrate）提供；
// 同样运行时 dlsym 取地址，避免链接期出现未定义符号。
typedef void (*MSHookFunctionFn)(void *symbol, void *hook, void **oldp);

static NSString *const kGraphicsDomain = @"com.apple.iokit.IOMobileGraphicsFamily";

/// 系统读取画布尺寸的内部函数（探针已确认本机可解析）。
typedef CFIndex (*GetAppIntegerFn)(CFStringRef, CFStringRef, id, Boolean *);
static GetAppIntegerFn orig_GetAppInteger = NULL;

// 内存缓存：hook 回调可能被高频触发，避免每次都拷贝偏好。
static BOOL gHasTarget = NO;
static BOOL gGuardEnabled = YES;
static NSInteger gTargetHeight = 0;
static NSInteger gTargetWidth = 0;
// 诊断日志限频：仅记录前若干次命中，避免高频读取刷爆日志。
static NSUInteger gHitLogBudget = 8;

static BOOL shouldLogHit(void) {
    if (gHitLogBudget == 0) return NO;
    gHitLogBudget--;
    return YES;
}

static void RGHookRefreshCache(void) {
    gHasTarget = [RGPreferences hasTargetSelected];
    gGuardEnabled = [RGPreferences guardEnabled];
    gTargetHeight = [RGPreferences targetHeight];
    gTargetWidth = [RGPreferences targetWidth];
}

static CFIndex HookGetAppInteger(CFStringRef key,
                                  CFStringRef applicationID,
                                  id container,
                                  Boolean *exists) {
    if (applicationID &&
        CFStringCompare(applicationID, (__bridge CFStringRef)kGraphicsDomain, 0) == kCFCompareEqualTo) {
        if (gHasTarget && gGuardEnabled) {
            if (CFStringCompare(key, CFSTR("canvas_height"), 0) == kCFCompareEqualTo) {
                if (exists) *exists = true;
                if (shouldLogHit()) RGLog(@"hook canvas_height -> %ld", (long)gTargetHeight);
                return gTargetHeight;
            }
            if (CFStringCompare(key, CFSTR("canvas_width"), 0) == kCFCompareEqualTo) {
                if (exists) *exists = true;
                if (shouldLogHit()) RGLog(@"hook canvas_width -> %ld", (long)gTargetWidth);
                return gTargetWidth;
            }
        }
    }
    return orig_GetAppInteger(key, applicationID, container, exists);
}

@implementation RGHook

+ (void)install {
    RGHookRefreshCache();
    void *sym = dlsym(RTLD_DEFAULT, "_CFPreferencesGetAppIntegerValueWithContainer");
    MSHookFunctionFn hookFn = (MSHookFunctionFn)dlsym(RTLD_DEFAULT, "MSHookFunction");
    if (!sym || !hookFn) {
        RGLog(@"RGHook skipped: unresolved sym=%p hook=%p", sym, (void *)hookFn);
        return;
    }
    hookFn(sym, (void *)HookGetAppInteger, (void **)&orig_GetAppInteger);
    RGLog(@"RGHook installed v%@ sym=%p target=%ldx%ld",
          RG_VERSION, sym, (long)gTargetHeight, (long)gTargetWidth);
}

+ (void)refreshCache {
    RGHookRefreshCache();
}

@end
