#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#include <atomic>
#include <thread>
#include <chrono>
#include <string>
#include "core/esp_core.hpp"
#include "core/memory.mm"
#include "core/ue4.mm"

static esp::Engine gEngine;
static std::atomic<int> gState{0};   // 0=未启动 1=初始化中 2=运行
static std::atomic<bool> gStop{false};

static void EngineThread(void) {
    while (!gStop.load()) {
        int st = gState.load();
        if (st == 0) {
            gState = 1;
            std::string log;
            bool ok = gEngine.Bootstrap("DeltaForceClient", log);
            gState = ok ? 2 : 0;
            if (!ok) std::this_thread::sleep_for(std::chrono::seconds(2));
        } else if (st == 2) {
            gEngine.Tick();
            std::this_thread::sleep_for(std::chrono::milliseconds(33));
        } else {
            std::this_thread::sleep_for(std::chrono::milliseconds(50));
        }
    }
}

static void EnsureEngine(void) {
    static std::once_flag once;
    std::call_once(once, [](){ std::thread(EngineThread).detach(); });
}

@interface PixHudView : CAShapeLayer
@property (nonatomic, strong) CADisplayLink* dispLink;
@end

@implementation PixHudView
- (instancetype)init {
    if ((self = [super init])) {
        self.contentsScale = UIScreen.mainScreen.nativeScale;
        self.strokeColor = [UIColor colorWithRed:0.2 green:1.0 blue:0.35 alpha:0.65].CGColor;
        self.fillColor = UIColor.clearColor.CGColor;
        self.lineWidth = 0.9;
        self.lineCap = kCALineCapRound;
        EnsureEngine();
        _dispLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick)];
        _dispLink.preferredFramesPerSecond = 30;
        [_dispLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
    return self;
}

- (void)tick {
    if (gState.load() != 2) return;
    if (self.superlayer) self.frame = self.superlayer.bounds;

    const CGFloat scale = self.contentsScale > 0 ? self.contentsScale : 1.0;
    esp::SetViewportSize((int)llround(self.bounds.size.width * scale),
                         (int)llround(self.bounds.size.height * scale));
    esp::Snapshot snap = gEngine.CopySnapshot();
    if (!snap.camera.valid) { self.path = NULL; return; }

    UIBezierPath* path = [UIBezierPath bezierPath];
    int drawn = 0;
    const CGFloat inv = 1.0 / scale;
    for (const auto& e : snap.entities) {
        if (e.resolvedBones < 6) continue;
        if (e.distance > 250.f) continue;
        for (int i = 0; i < esp::kSkeletonLinkCount; i++) {
            const esp::BoneLink& L = esp::kSkeletonLinks[i];
            if (!e.have[L.a] || !e.have[L.b]) continue;
            float ax, ay, bx, by;
            if (!esp::WorldToScreen(snap.camera, e.bones[L.a], ax, ay)) continue;
            if (!esp::WorldToScreen(snap.camera, e.bones[L.b], bx, by)) continue;
            [path moveToPoint:CGPointMake(ax * inv, ay * inv)];
            [path addLineToPoint:CGPointMake(bx * inv, by * inv)];
        }
        if (++drawn > 100) break;
    }
    self.path = path.CGPath;
}
@end
