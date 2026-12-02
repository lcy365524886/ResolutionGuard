#import "RGPreferences.h"
#import <CoreFoundation/CoreFoundation.h>

NSString *const RGSelectionOriginal = @"original";

// 旧版本（1.3.0）写死的 14 Pro Max 选择值，升级后映射到 2796×1290 组。
static NSString *const RGSelectionLegacyProMax = @"iphone14promax";

// 分辨率预设表（竖屏 高×宽）。同分辨率的机型合并为一项。
// 数据来源：Apple 官方技术规格（14/15/16/17/18 系列）。
static NSArray<NSDictionary *> *RGPresetTable(void) {
    static NSArray *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = @[
            @{ @"value": @"2532x1170",
               @"title": @"iPhone 14 · 2532×1170",
               @"height": @(2532), @"width": @(1170) },
            @{ @"value": @"2556x1179",
               @"title": @"iPhone 14 Pro / 15 / 15 Pro / 16 · 2556×1179",
               @"height": @(2556), @"width": @(1179) },
            @{ @"value": @"2778x1284",
               @"title": @"iPhone 14 Plus · 2778×1284",
               @"height": @(2778), @"width": @(1284) },
            @{ @"value": @"2796x1290",
               @"title": @"iPhone 14 Pro Max / 15 Plus / 15 Pro Max / 16 Plus · 2796×1290",
               @"height": @(2796), @"width": @(1290) },
            @{ @"value": @"2622x1206",
               @"title": @"iPhone 16 Pro / 17 / 17 Pro / 18 Pro · 2622×1206",
               @"height": @(2622), @"width": @(1206) },
            @{ @"value": @"2868x1320",
               @"title": @"iPhone 16 Pro Max / 17 Pro Max / 18 Pro Max · 2868×1320",
               @"height": @(2868), @"width": @(1320) },
            @{ @"value": @"2736x1260",
               @"title": @"iPhone 17 Air / Air · 2736×1260",
               @"height": @(2736), @"width": @(1260) },
        ];
    });
    return table;
}

static NSString *const kRGPreferenceBundle = @"com.lcy.resolutionguard";

static id _RGObject(NSString *key) {
    return (__bridge id)CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                 (__bridge CFStringRef)kRGPreferenceBundle);
}

static void _RGSetObject(NSString *key, id _Nullable value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFTypeRef)value,
                             (__bridge CFStringRef)kRGPreferenceBundle);
    CFPreferencesAppSynchronize((__bridge CFStringRef)kRGPreferenceBundle);
}

@implementation RGPreferences

+ (NSArray<NSDictionary *> *)presets {
    return RGPresetTable();
}

+ (NSArray<NSString *> *)presetTitles {
    NSMutableArray *titles = [NSMutableArray arrayWithObject:@"本机原生分辨率"];
    for (NSDictionary *p in RGPresetTable()) {
        [titles addObject:p[@"title"]];
    }
    return titles;
}

+ (NSArray<NSString *> *)presetValues {
    NSMutableArray *values = [NSMutableArray arrayWithObject:RGSelectionOriginal];
    for (NSDictionary *p in RGPresetTable()) {
        [values addObject:p[@"value"]];
    }
    return values;
}

+ (NSDictionary *_Nullable)presetForValue:(NSString *)value {
    if (![value isKindOfClass:NSString.class] || value.length == 0) return nil;
    if ([value isEqualToString:RGSelectionOriginal]) return nil;
    // 旧值别名兼容。
    NSString *lookup = [value isEqualToString:RGSelectionLegacyProMax] ? @"2796x1290" : value;
    for (NSDictionary *p in RGPresetTable()) {
        if ([p[@"value"] isEqualToString:lookup]) return p;
    }
    return nil;
}

+ (NSString *)selection {
    id v = _RGObject(@"selection");
    if (![v isKindOfClass:NSString.class]) return RGSelectionOriginal;
    NSString *s = (NSString *)v;
    if (s.length == 0) return RGSelectionOriginal; // 默认本机原生，从本机读取，不强制指定目标。
    return s;
}

+ (void)setSelection:(NSString *)selection {
    _RGSetObject(@"selection", selection ?: RGSelectionOriginal);
}

+ (BOOL)hasTargetSelected {
    return [self presetForValue:[self selection]] != nil;
}

+ (NSInteger)targetHeight {
    NSDictionary *p = [self presetForValue:[self selection]];
    return p ? [p[@"height"] integerValue] : 0;
}

+ (NSInteger)targetWidth {
    NSDictionary *p = [self presetForValue:[self selection]];
    return p ? [p[@"width"] integerValue] : 0;
}

+ (BOOL)guardEnabled {
    id v = _RGObject(@"guardEnabled");
    if ([v isKindOfClass:NSNumber.class]) return [(NSNumber *)v boolValue];
    return YES; // 默认开启守护
}

+ (void)setGuardEnabled:(BOOL)enabled {
    _RGSetObject(@"guardEnabled", @(enabled));
}

@end
