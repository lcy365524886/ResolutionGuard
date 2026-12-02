#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 分辨率写入 / 生效 / 还原核心。
/// 底层：写 com.apple.iokit.IOMobileGraphicsFamily.plist 的 canvas_height / canvas_width，
/// 重载 cfprefsd 后重启 backboardd 使分辨率生效。
@interface RGResolution : NSObject

/// 偏好 plist 绝对路径。
+ (NSString *)preferencesPath;

/// 数值合法性校验（100 < value < 10000）。
+ (BOOL)isValidDimension:(NSInteger)value;

/// 静写目标分辨率到 plist，不重启显示栈。
+ (BOOL)writePlistHeight:(NSInteger)height width:(NSInteger)width error:(NSError **)error;

/// 写入指定分辨率并重启显示栈立即生效。必须在后台队列调用。
+ (BOOL)applyHeight:(NSInteger)height width:(NSInteger)width error:(NSError **)error;

/// 删除自定义分辨率配置并重启显示栈，恢复原生分辨率。后台队列调用。
+ (BOOL)restoreOriginalWithError:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
