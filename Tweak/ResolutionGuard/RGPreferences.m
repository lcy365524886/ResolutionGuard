#import "RGPreferences.h"
#import <CoreFoundation/CoreFoundation.h>

NSString *const RGSelectionOriginal = @"original";
NSString *const RGSelectionProMax   = @"iphone14promax";

static NSString *const kRGPreferenceBundle = @"com.lcy.resolutionguard";

// iPhone 14 Pro Max 原生分辨率（竖屏 高×宽）
static const NSInteger kProMaxHeight = 2796;
static const NSInteger kProMaxWidth  = 1290;

static id _RGObject(NSString *key) {
    return (__bridge id)CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                 (__bridge CFStringRef)kRGPreferenceBundle);
}

static void _RGSetObject(NSString *key, id _Nullable value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             (__bridge CFTypeRef)value,
                             (__bridge CFStringRef)kRGPreferenceBundle);
    CFPreferencesAppSynchronize((__bridge CFStringRef)kRGPreferenceBundle);
}

@implementation RGPreferences

+ (NSString *)selection {
    NSString *v = _RGObject(@"selection");
    return [v isKindOfClass:NSString.class] ? v : RGSelectionProMax;
}

+ (void)setSelection:(NSString *)selection {
    _RGSetObject(@"selection", selection ?: RGSelectionOriginal);
}

+ (BOOL)isProMaxSelected {
    return [[self selection] isEqualToString:RGSelectionProMax];
}

+ (BOOL)guardEnabled {
    id v = _RGObject(@"guardEnabled");
    if ([v isKindOfClass:NSNumber.class]) return [(NSNumber *)v boolValue];
    return YES; // 默认开启自愈
}

+ (void)setGuardEnabled:(BOOL)enabled {
    _RGSetObject(@"guardEnabled", @(enabled));
}

+ (NSInteger)proMaxHeight { return kProMaxHeight; }
+ (NSInteger)proMaxWidth  { return kProMaxWidth; }

@end
