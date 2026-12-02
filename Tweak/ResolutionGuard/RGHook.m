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
static BOOL gProMaxSelected = YES;
static BOOL gGuardEnabled = YES;
// 诊断日志限频：仅记录前若干次命中，避免高频读取刷爆日志。
static NSUInteger gHitLogBudget = 8;

static BOOL shouldLogHit(void) {
    if (gHitLogBudget == 0) return NO;
    gHitLogBudget--;
    return YES;
}

static void RGHookRefreshCache(void) {
    gProMaxSelected = [RGPreferences isProMaxSelected];
    gGuardEnabled = [RGPreferences guardEnabled];
}

static CFIndex HookGetAppInteger(CFStringRef key,
                                  CFStringRef applicationID,
                                  id container,
                                  Boolean *exists) {
    if (applicationID &&
        CFStringCompare(applicationID, (__bridge CFStringRef)kGraphicsDomain, 0) == kCFCompareEqualTo) {
        if (gProMaxSelected && gGuardEnabled) {
            if (CFStringCompare(key, CFSTR("canvas_height"), 0) == kCFCompareEqualTo) {
                if (exists) *exists = true;
                if (shouldLogHit()) RGLog(@"hook canvas_height -> 2796");
                return 2796;
            }
            if (CFStringCompare(key, CFSTR("canvas_width"), 0) == kCFCompareEqualTo) {
                if (exists) *exists = true;
                if (shouldLogHit()) RGLog(@"hook canvas_width -> 1290");
                return 1290;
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
    RGLog(@"RGHook installed v%@ sym=%p", RG_VERSION, sym);
}

+ (void)refreshCache {
    RGHookRefreshCache();
}

@end
