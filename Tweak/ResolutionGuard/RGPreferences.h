#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 选择项：本机原生分辨率（默认，从本机读取，不强制指定目标）。
extern NSString *const RGSelectionOriginal;

/// 单个分辨率预设。
/// 字典键：value(NSString) / title(NSString) / height(NSNumber) / width(NSNumber)。
@interface RGPreferences : NSObject

/// 全部可选预设（不含“本机原生”），按展示顺序排列。
+ (NSArray<NSDictionary *> *)presets;

/// 面板 validTitles：首项为“本机原生分辨率”，其后为各预设标题。
+ (NSArray<NSString *> *)presetTitles;

/// 面板 validValues：与 presetTitles 一一对应。
+ (NSArray<NSString *> *)presetValues;

/// 当前选择；缺省 / 非法值回退为本机原生 RGSelectionOriginal。
+ (NSString *)selection;
+ (void)setSelection:(NSString *)selection;

/// 是否选中了某个具体预设（非本机原生）。
+ (BOOL)hasTargetSelected;

/// 选中预设的目标尺寸（竖屏 高×宽）；本机原生 / 未命中时返回 0。
+ (NSInteger)targetHeight;
+ (NSInteger)targetWidth;

/// 守护开关：开启后被还原会自动保持目标分辨率；默认开启。
+ (BOOL)guardEnabled;
+ (void)setGuardEnabled:(BOOL)enabled;

@end

NS_ASSUME_NONNULL_END
