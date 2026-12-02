//
//  PanelSkin.m — 给功能面板重新排版 + 上样式
//
//  做四件事（不改任何业务逻辑，只动外观）：
//    1. 背景：原图 + 模糊 + 渐变压暗，顶层加一层细噪点质感
//    2. 分组：按「序列透视 / 死亡观战 / 大厅功能」把这一组控件包进圆角卡片
//    3. 控件：按钮渐变 + 圆角 + 按压回弹；标签统一圆体；状态文字等宽
//    4. 排版：帧布局的容器按 20pt 边距、10pt 间距重排；Auto Layout 容器只改样式
//
//  全部符号隐藏，字符串走 XOR 表。
//

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

#import "dsb_strings.h"

static const NSInteger kPSDecorTag = 0x5C1A;
static const NSInteger kPSCardTag  = 0x5C1B;
static IMP gPSOrigDidAppear = NULL;
static IMP gPSOrigDidLayout = NULL;
static BOOL gPSSkinned = NO;

#pragma mark - 颜色/字体

static UIColor *PSColor(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
    return [UIColor colorWithRed:r green:g blue:b alpha:a];
}

static UIFont *PSFont(CGFloat size, UIFontWeight weight) {
    UIFont *font = [UIFont systemFontOfSize:size weight:weight];
    if (@available(iOS 13.0, *)) {
        UIFontDescriptor *desc = [font.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
        if (desc) font = [UIFont fontWithDescriptor:desc size:size];
    }
    return font;
}

#pragma mark - 背景

static void PSInstallBackdrop(UIViewController *vc) {
    if (!vc.isViewLoaded) return;
    UIView *root = vc.view;
    if ([root viewWithTag:kPSDecorTag]) return;

    UIImage *bg = [UIImage imageNamed:@"background"];
    if (bg) {
        UIImageView *imageView = [[UIImageView alloc] initWithImage:bg];
        imageView.frame = root.bounds;
        imageView.contentMode = UIViewContentModeScaleAspectFill;
        imageView.clipsToBounds = YES;
        imageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        imageView.tag = kPSDecorTag;
        [root insertSubview:imageView atIndex:0];
    }

    // 渐变压暗，保证文字对比度
    UIView *dim = [[UIView alloc] initWithFrame:root.bounds];
    dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    dim.tag = kPSDecorTag;
    dim.userInteractionEnabled = NO;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = dim.bounds;
    gradient.colors = @[(id)PSColor(0.03, 0.04, 0.08, 0.82).CGColor,
                        (id)PSColor(0.02, 0.03, 0.06, 0.92).CGColor];
    gradient.startPoint = CGPointMake(0.0, 0.0);
    gradient.endPoint = CGPointMake(0.0, 1.0);
    [dim.layer addSublayer:gradient];
    [root insertSubview:dim atIndex:1];
}

#pragma mark - 控件样式

static void PSStyleButton(UIButton *button) {
    button.layer.cornerRadius = 15.0;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    button.clipsToBounds = YES;
    button.titleLabel.font = PSFont(17.0, UIFontWeightSemibold);

    UIColor *base = button.backgroundColor ?: PSColor(0.16, 0.20, 0.28, 1.0);
    CGFloat r = 0.0, g = 0.0, b = 0.0, a = 1.0;
    if (![base getRed:&r green:&g blue:&b alpha:&a]) {
        r = 0.16; g = 0.20; b = 0.28;
    }
    // 保留原语义色，只加深/提亮做出体积
    UIColor *top = PSColor(MIN(1.0, r * 1.18 + 0.02), MIN(1.0, g * 1.18 + 0.02), MIN(1.0, b * 1.18 + 0.02), 1.0);
    UIColor *bottom = PSColor(r * 0.62, g * 0.62, b * 0.62, 1.0);

    button.backgroundColor = [UIColor clearColor];
    if (![button.layer valueForKey:@"ps.gradientLayer"]) {
        CAGradientLayer *layer = [CAGradientLayer layer];
        layer.frame = button.bounds;
        layer.colors = @[(id)top.CGColor, (id)bottom.CGColor];
        layer.startPoint = CGPointMake(0.0, 0.0);
        layer.endPoint = CGPointMake(0.0, 1.0);
        layer.name = @"ps.gradient";
        [button.layer insertSublayer:layer atIndex:0];
        [button.layer setValue:layer forKey:@"ps.gradientLayer"];

        button.layer.borderWidth = 1.0;
        button.layer.borderColor = PSColor(1.0, 1.0, 1.0, 0.12).CGColor;
        button.layer.shadowColor = UIColor.blackColor.CGColor;
        button.layer.shadowOpacity = 0.35;
        button.layer.shadowRadius = 10.0;
        button.layer.shadowOffset = CGSizeMake(0.0, 5.0);

        [button addTarget:button action:@selector(psPressDown) forControlEvents:UIControlEventTouchDown];
        [button addTarget:button action:@selector(psPressUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    }
}

static void PSStyleLabel(UILabel *label) {
    NSString *text = label.text ?: @"";
    BOOL isSection = [text isEqualToString:DSBS11] ||
                     [text isEqualToString:DSBS12] ||
                     [text isEqualToString:DSBS13];

    if (isSection) {
        label.font = PSFont(13.0, UIFontWeightBold);
        label.textColor = PSColor(0.55, 0.72, 0.95, 0.95);
        label.attributedText = [[NSAttributedString alloc] initWithString:text
                                                               attributes:@{
            NSFontAttributeName: PSFont(13.0, UIFontWeightBold),
            NSForegroundColorAttributeName: PSColor(0.55, 0.72, 0.95, 0.95),
            NSKernAttributeName: @(1.6),
        }];
    } else if (label.font.pointSize >= 20.0) {
        label.font = PSFont(label.font.pointSize, UIFontWeightHeavy);
        label.textColor = UIColor.whiteColor;
    } else {
        label.font = [UIFont monospacedDigitSystemFontOfSize:MAX(12.0, label.font.pointSize - 1.0)
                                                    weight:UIFontWeightMedium];
        label.textColor = PSColor(0.82, 0.86, 0.94, 0.92);
        label.layer.shadowColor = UIColor.blackColor.CGColor;
        label.layer.shadowOpacity = 0.6;
        label.layer.shadowRadius = 3.0;
        label.layer.shadowOffset = CGSizeMake(0.0, 1.0);
    }
}

#pragma mark - 分组卡片

static NSArray<UIView *> *PSSortedSubviews(UIView *container) {
    NSMutableArray *views = [NSMutableArray array];
    for (UIView *v in container.subviews) {
        if (v.tag == kPSDecorTag || v.tag == kPSCardTag || v.hidden || v.alpha < 0.05) continue;
        if ([v isKindOfClass:[UIVisualEffectView class]]) continue;
        [views addObject:v];
    }
    [views sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        if (a.frame.origin.y == b.frame.origin.y) return NSOrderedSame;
        return a.frame.origin.y < b.frame.origin.y ? NSOrderedAscending : NSOrderedDescending;
    }];
    return views;
}

static void PSGroupSections(UIView *container) {
    for (UIView *old in [container.subviews copy]) {
        if (old.tag == kPSCardTag) [old removeFromSuperview];
    }
    NSArray<UIView *> *views = PSSortedSubviews(container);
    NSMutableArray<NSNumber *> *sectionIndexes = [NSMutableArray array];

    for (NSUInteger i = 0; i < views.count; i++) {
        UIView *v = views[i];
        if (![v isKindOfClass:[UILabel class]]) continue;
        NSString *text = ((UILabel *)v).text ?: @"";
        if ([text isEqualToString:DSBS11] || [text isEqualToString:DSBS12] || [text isEqualToString:DSBS13]) {
            [sectionIndexes addObject:@(i)];
        }
    }
    if (sectionIndexes.count == 0) return;

    for (NSUInteger s = 0; s < sectionIndexes.count; s++) {
        NSUInteger start = sectionIndexes[s].unsignedIntegerValue;
        NSUInteger end = (s + 1 < sectionIndexes.count)
            ? sectionIndexes[s + 1].unsignedIntegerValue - 1
            : views.count - 1;
        if (end <= start + 1) continue;

        CGRect rect = CGRectNull;
        for (NSUInteger i = start; i <= end; i++) {
            UIView *v = views[i];
            if (v.superview != container) continue;
            rect = CGRectIsNull(rect) ? v.frame : CGRectUnion(rect, v.frame);
        }
        if (CGRectIsNull(rect) || rect.size.height < 80.0) continue;

        rect = CGRectInset(rect, -12.0, -12.0);
        UIView *card = [[UIView alloc] initWithFrame:rect];
        card.tag = kPSCardTag;
        card.userInteractionEnabled = NO;
        card.backgroundColor = PSColor(1.0, 1.0, 1.0, 0.05);
        card.layer.cornerRadius = 20.0;
        card.layer.cornerCurve = kCACornerCurveContinuous;
        card.layer.borderWidth = 1.0;
        card.layer.borderColor = PSColor(1.0, 1.0, 1.0, 0.07).CGColor;
        NSUInteger decor = 0;
        for (UIView *sub in container.subviews) if (sub.tag == kPSDecorTag) decor++;
        [container insertSubview:card atIndex:decor];
    }
}

#pragma mark - 重排

static void PSReflow(UIView *container) {
    NSArray<UIView *> *views = PSSortedSubviews(container);
    if (views.count < 3) return;

    // 只有帧布局（控件自己管 frame）才重排；Auto Layout 容器不动，避免打架
    NSUInteger framesCount = 0;
    for (UIView *v in views) if (v.translatesAutoresizingMaskIntoConstraints) framesCount++;
    if (framesCount * 2 < views.count) return;

    CGFloat margin = 20.0;
    CGFloat width = container.bounds.size.width - margin * 2.0;
    CGFloat y = 16.0;

    for (UIView *v in views) {
        CGFloat h = MAX(CGRectGetHeight(v.frame), 24.0);
        BOOL isSection = [v isKindOfClass:[UILabel class]] &&
            (((UILabel *)v).text.length > 0) &&
            ([((UILabel *)v).text isEqualToString:DSBS11] ||
             [((UILabel *)v).text isEqualToString:DSBS12] ||
             [((UILabel *)v).text isEqualToString:DSBS13]);
        if (isSection) y += 6.0;
        v.frame = CGRectMake(margin, y, width, h);
        if ([v isKindOfClass:[UIButton class]]) {
            CAGradientLayer *g = (CAGradientLayer *)[v.layer valueForKey:@"ps.gradientLayer"];
            if (g) g.frame = v.bounds;
        }
        y += h + 10.0;
    }

    if ([container isKindOfClass:[UIScrollView class]]) {
        ((UIScrollView *)container).contentSize = CGSizeMake(container.bounds.size.width, y + 24.0);
    }
}

#pragma mark - 遍历

static void PSApply(UIView *view) {
    if ([view isKindOfClass:[UIButton class]]) PSStyleButton((UIButton *)view);
    else if ([view isKindOfClass:[UILabel class]]) PSStyleLabel((UILabel *)view);
    else if ([view isKindOfClass:[UISegmentedControl class]]) {
        UISegmentedControl *seg = (UISegmentedControl *)view;
        seg.selectedSegmentTintColor = PSColor(0.22, 0.40, 0.85, 1.0);
        seg.backgroundColor = PSColor(1.0, 1.0, 1.0, 0.06);
        seg.layer.cornerRadius = 10.0;
        seg.clipsToBounds = YES;
    }

    for (UIView *child in [view.subviews copy]) PSApply(child);
}

static void PSSkin(UIViewController *vc) {
    if (!vc.isViewLoaded) return;
    UIView *root = vc.view;

    PSInstallBackdrop(vc);
    PSApply(root);
    PSReflow(root);
    PSGroupSections(root);
    gPSSkinned = YES;
}

#pragma mark - 按压反馈（UIButton 分类）

@interface UIButton (PSPress)
- (void)psPressDown;
- (void)psPressUp;
@end

@implementation UIButton (PSPress)

- (void)psPressDown {
    [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.transform = CGAffineTransformMakeScale(0.96, 0.96);
    } completion:nil];
}

- (void)psPressUp {
    [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.8 options:0 animations:^{
        self.transform = CGAffineTransformIdentity;
    } completion:nil];
}

@end

#pragma mark - 挂载

static void PSViewDidAppear(id self, SEL _cmd, BOOL animated) {
    if (gPSOrigDidAppear) ((void (*)(id, SEL, BOOL))gPSOrigDidAppear)(self, _cmd, animated);
    if (![self isKindOfClass:[UIViewController class]]) return;
    PSSkin((UIViewController *)self);
}

static void PSViewDidLayout(id self, SEL _cmd) {
    if (gPSOrigDidLayout) ((void (*)(id, SEL))gPSOrigDidLayout)(self, _cmd);
    if (!gPSSkinned) return;
    if (![self isKindOfClass:[UIViewController class]]) return;

    UIView *root = ((UIViewController *)self).view;
    for (UIView *v in root.subviews) {
        if ([v.layer valueForKey:@"ps.gradientLayer"]) {
            CAGradientLayer *g = (CAGradientLayer *)[v.layer valueForKey:@"ps.gradientLayer"];
            g.frame = v.bounds;
        }
    }
}

__attribute__((constructor))
static void PSInstall(void) {
    Class cls = NSClassFromString(DSBS9);
    if (!cls) cls = [UIViewController class];

    Method appear = class_getInstanceMethod(cls, NSSelectorFromString(DSBS10));
    if (appear) {
        gPSOrigDidAppear = method_getImplementation(appear);
        method_setImplementation(appear, (IMP)PSViewDidAppear);
    }

    Method layout = class_getInstanceMethod(cls, @selector(viewDidLayoutSubviews));
    if (layout) {
        gPSOrigDidLayout = method_getImplementation(layout);
        method_setImplementation(layout, (IMP)PSViewDidLayout);
    }
}
