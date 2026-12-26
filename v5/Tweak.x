#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

// V5：不新建 UIWindow / UIView；只在游戏根视图的 layer 上挂一层 CAShapeLayer。
// 引擎采样用 DFMTrollESP 的 UE4 核心（偏移/骨骼名映射），绘制仍然只用一层 layer。
@interface PixHudView : CAShapeLayer
@end

static void Install(void) {
    UIWindow* kw = nil;
    for (UIWindow* w in UIApplication.sharedApplication.windows) {
        if (w.isKeyWindow) { kw = w; break; }
    }
    UIView* rootView = kw.rootViewController.view;
    if (!kw || !rootView) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ Install(); });
        return;
    }
    for (CALayer* l in rootView.layer.sublayers) {
        if ([l isKindOfClass:[PixHudView class]]) { l.frame = rootView.bounds; return; }
    }
    PixHudView* hud = [PixHudView layer];
    hud.frame = rootView.bounds;
    [rootView.layer addSublayer:hud];
}

__attribute__((constructor)) static void GfxBootInit(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        Install();
    });
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        (void)note;
        Install();
    }];
}
