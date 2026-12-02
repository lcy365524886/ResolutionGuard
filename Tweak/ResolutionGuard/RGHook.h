#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// B 版常驻守护：hook 系统读取画布尺寸的取值函数。
/// 系统每次读取 com.apple.iokit.IOMobileGraphicsFamily 的 canvas_width/height 时，
/// 若偏好选中 14 Pro Max 且守护开启，直接返回目标值；否则放行原函数。
/// 不写系统文件、不杀进程、不依赖 respring 后补写。
@interface RGHook : NSObject

/// 安装 hook（在 dylib 注入后调用一次）。
+ (void)install;

/// 偏好切换后刷新内存缓存。
+ (void)refreshCache;

@end

NS_ASSUME_NONNULL_END
