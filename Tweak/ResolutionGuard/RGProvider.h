#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 分辨率守护内核（B 版）。
/// 常驻守护由 RGHook 取值链路完成；本类只负责面板触发的一次性立即动作：
/// 应用 14 Pro Max / 还原原生，并同步刷新 hook 内存缓存。
@interface RGProvider : NSObject

+ (instancetype)sharedInstance;

/// 启动：注册面板通知。
- (void)startGuard;

/// 立即应用 14 Pro Max 分辨率（写配置并重启显示栈生效）。
- (void)applyProMax;

/// 还原原生分辨率并关闭守护。
- (void)restoreOriginal;

@end

NS_ASSUME_NONNULL_END
