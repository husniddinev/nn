#include <IOKit/IOKitLib.h>
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#include <sys/sysctl.h>
#include <sys/statvfs.h>
#include <dlfcn.h>
#include <mach/mach.h>
#include <mach/mach_vm.h>

#include <objc/runtime.h>

static NSDictionary *cfg(void){return [NSDictionary dictionaryWithContentsOfFile:@"/Library/Application Support/Apple/SystemProfiler/m1_config.plist"]?:@{};}
static NSString *sVal(NSString *k,NSString *d){NSString *v=cfg()[k];return v.length?v:d;}
@implementation NSString (M1Spoof)
- (void)m1_drawWithRect:(NSRect)rect options:(NSStringDrawingOptions)options attributes:(NSDictionary<NSAttributedStringKey, id> *)attrs context:(NSStringDrawingContext *)context {
    NSString *s = self;
    if ([s containsString:@"MHz"] && ([s containsString:@"LPDDR"] || [s containsString:@"DDR"])) {
        s = sVal(@"ram", @"16 ГБ");
    }
    [s m1_drawWithRect:rect options:options attributes:attrs context:context];
}
@end


static void install_btn_monitor(void) {
    [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown handler:^NSEvent *(NSEvent *ev) {
        NSWindow *w = ev.window;
        if (w && w.contentView) {
            NSPoint raw = ev.locationInWindow;
            if (raw.x >= 200.0 && raw.x <= 380.0 && raw.y >= 95.0 && raw.y <= 150.0) {
                NSMutableArray *q = [NSMutableArray arrayWithObject:w.contentView];
                while (q.count > 0) {
                    NSView *v = q.firstObject; [q removeObjectAtIndex:0];
                    [q addObjectsFromArray:v.subviews];
                    if ([v isKindOfClass:[NSControl class]]) {
                        NSRect rf = [v convertRect:v.bounds toView:nil];
                        if (rf.origin.y < 200.0 && rf.origin.x > 180.0 && rf.origin.x < 350.0) {
                            [(NSControl *)v performClick:nil];
                            return nil;
                        }
                    }
                }
            }
        }
        return ev;
    }];
}

static void install_str_swizzle(void) {
    Method m1 = class_getInstanceMethod([NSString class], @selector(drawWithRect:options:attributes:context:));
    Method m2 = class_getInstanceMethod([NSString class], @selector(m1_drawWithRect:options:attributes:context:));
    if (m1 && m2) method_exchangeImplementations(m1, m2);
    install_btn_monitor();
}

static void patchAbout(void);
static void patchSysInfo(void);

extern CFStringRef ASI_CopyCPUDescription(void);
extern CFStringRef ASI_CopyCPUKind(void);
extern CFStringRef ASI_CopyCurrentCPUDescription(void);
extern CFStringRef ASI_GetCurrentCPUDescriptionWithFormat(int f);
extern CFStringRef ASI_GetLocalizedCPUDescriptionForCPUDescription(CFStringRef d);
extern CFStringRef ASI_GetLocalizedMarketingName(void);
extern CFStringRef ASI_CopyComputerModelName(void);
extern CFStringRef ASI_CopyRAMDescription(void);
extern CFStringRef ASI_CopyCurrentRAMDescription(void);
extern CFStringRef ASI_CopyCurrentRAMDescriptionWithType(int t);

static NSString *realSerial(void) {
    static NSString *rs = nil; static dispatch_once_t once;
    dispatch_once(&once, ^{
        io_service_t pexp = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"));
        if (pexp) {
            CFTypeRef sn = IORegistryEntryCreateCFProperty(pexp, CFSTR("IOPlatformSerialNumber"), kCFAllocatorDefault, 0);
            if (sn) { rs = [(__bridge NSString *)sn copy]; CFRelease(sn); }
            IOObjectRelease(pexp);
        }
    });
    return rs ?: @"";
}
static BOOL isAir(void) { return [sVal(@"model", @"Pro") isEqualToString:@"Air"]; }
CFStringRef c_cpu(void) { return CFSTR("Apple M1"); }
CFStringRef c_cpuf(int f) { return CFSTR("Apple M1"); }
CFStringRef c_cpul(CFStringRef d) { return CFSTR("Apple M1"); }
CFStringRef c_mkt(void) { return isAir() ? CFSTR("MacBook Air (M1, 2020)") : CFSTR("MacBook Pro (13-inch, M1, 2020)"); }
CFStringRef c_nm(void) { return isAir() ? CFSTR("MacBook Air") : CFSTR("MacBook Pro"); }
CFStringRef c_ram(void) { return (CFStringRef)CFRetain((__bridge CFStringRef)sVal(@"ram", @"16 ГБ")); }
CFStringRef c_ramt(int t) { return (CFStringRef)CFRetain((__bridge CFStringRef)sVal(@"ram", @"16 ГБ")); }

struct ip_s { void *n; void *o; };
__attribute__((used)) static const struct ip_s ips[] __attribute__((section("__DATA,__interpose"))) = {
    {(void*)c_cpu,(void*)ASI_CopyCPUDescription},{(void*)c_cpu,(void*)ASI_CopyCPUKind},
    {(void*)c_cpu,(void*)ASI_CopyCurrentCPUDescription},{(void*)c_cpuf,(void*)ASI_GetCurrentCPUDescriptionWithFormat},
    {(void*)c_cpul,(void*)ASI_GetLocalizedCPUDescriptionForCPUDescription},{(void*)c_mkt,(void*)ASI_GetLocalizedMarketingName},
    {(void*)c_nm,(void*)ASI_CopyComputerModelName},{(void*)c_ram,(void*)ASI_CopyRAMDescription},
    {(void*)c_ram,(void*)ASI_CopyCurrentRAMDescription},{(void*)c_ramt,(void*)ASI_CopyCurrentRAMDescriptionWithType},
};


CFTypeRef my_IORegistryEntryCreateCFProperty(io_registry_entry_t entry, CFStringRef key, CFAllocatorRef allocator, IOOptionBits options) {
    if (isAir() && key && CFStringCompare(key, CFSTR("product-name"), 0) == kCFCompareEqualTo) return CFDataCreate(kCFAllocatorDefault, (const UInt8 *)"MacBook Air (M1, 2020)\0", 23);
    if (key && (CFStringCompare(key, CFSTR("dimm-speeds"), 0) == kCFCompareEqualTo ||
                CFStringCompare(key, CFSTR("dimm-types"), 0) == kCFCompareEqualTo)) {
        return NULL;
    }
    return IORegistryEntryCreateCFProperty(entry, key, allocator, options);
}

static void hook_sym(void *h, const char *n, void *rep) {
    void *t = dlsym(h, n);
    if (!t || t == rep) return;
    mach_vm_address_t pg = (mach_vm_address_t)t & ~(mach_vm_address_t)0xFFF;
    if (mach_vm_protect(mach_task_self(), pg, 0x2000, FALSE, VM_PROT_READ|VM_PROT_WRITE|VM_PROT_COPY) == KERN_SUCCESS) {
        uint8_t *p = (uint8_t *)t;
        p[0] = 0x48; p[1] = 0xB8; *(uint64_t *)(p + 2) = (uint64_t)rep; p[10] = 0xFF; p[11] = 0xE0;
        mach_vm_protect(mach_task_self(), pg, 0x2000, FALSE, VM_PROT_READ|VM_PROT_EXECUTE);
    }
}

static void install_asi_hooks(void) {
    void *h = dlopen("/System/Library/PrivateFrameworks/AppleSystemInfo.framework/AppleSystemInfo", RTLD_NOW);
    if (!h) h = RTLD_DEFAULT;
    hook_sym(h, "ASI_CopyCPUDescription", (void*)c_cpu);
    hook_sym(h, "ASI_CopyCPUKind", (void*)c_cpu);
    hook_sym(h, "ASI_CopyCurrentCPUDescription", (void*)c_cpu);
    hook_sym(h, "ASI_GetCurrentCPUDescriptionWithFormat", (void*)c_cpuf);
    hook_sym(h, "ASI_GetLocalizedCPUDescriptionForCPUDescription", (void*)c_cpul);
    hook_sym(h, "ASI_GetLocalizedMarketingName", (void*)c_mkt);
    hook_sym(h, "ASI_CopyComputerModelName", (void*)c_nm);
    hook_sym(h, "ASI_CopyRAMDescription", (void*)c_ram);

}
@implementation NSWindow (M1AboutNoFlicker)
- (void)m1_makeKeyAndOrderFront:(id)sender {
    patchSysInfo();
    [self m1_makeKeyAndOrderFront:sender];
    patchSysInfo();
}
@end

static void patchSysInfo(void) {
    NSString *mn = isAir() ? @"MacBook Air" : @"MacBook Pro";
    NSString *mi = isAir() ? @"MacBookAir10,1" : @"MacBookPro17,1";
    for (NSWindow *w in [NSApp windows]) {
        if (!w.contentView) continue;
        NSMutableArray *q = [NSMutableArray arrayWithObject:w.contentView];
        while (q.count > 0) {
            NSView *v = q.firstObject; [q removeObjectAtIndex:0];
            [q addObjectsFromArray:v.subviews];

            if (w.frame.size.width < 420 && [v isKindOfClass:[NSTextField class]]) {
                NSTextField *tf = (NSTextField *)v;
                NSString *sv = tf.stringValue;
                if (isAir() && [sv isEqualToString:@"MacBook Pro"]) tf.stringValue = @"MacBook Air";
                if (isAir() && [sv isEqualToString:@"13-inch, M1, 2020"]) tf.stringValue = @"M1, 2020";
                if ([sv isEqualToString:realSerial()]) tf.stringValue = sVal(@"serial", @"000000000000");
                if ([sv isEqualToString:@"Процессор"]) {
                    tf.stringValue = @"Чип"; if ([sv isEqualToString:realSerial()]) tf.stringValue = sVal(@"serial", @"000000000000");
                } else if ([sv containsString:@"Графика"] || [sv containsString:@"Iris"] || [sv containsString:@"1536"]) {
                    tf.hidden = YES;
                    NSView *svw = tf.superview;
                    while (svw && ![svw isKindOfClass:[NSGridView class]]) svw = svw.superview;
                    if ([svw isKindOfClass:[NSGridView class]]) {
                        NSGridView *gv = (NSGridView *)svw;
                        for (NSInteger r = 0; r < gv.numberOfRows; r++) {
                            NSGridRow *row = [gv rowAtIndex:r];
                            for (NSInteger c = 0; c < gv.numberOfColumns; c++) {
                                if ([gv cellAtColumnIndex:c rowIndex:r].contentView == tf) row.hidden = YES;
                            }
                        }
                    }
                    NSRect wf = w.frame;
                    if (wf.size.height > 495.0) { wf.size.height = 480.0; [w setFrame:wf display:YES]; }
                }
            }

            if ([v isKindOfClass:[NSTextView class]]) {
                NSTextView *tv = (NSTextView *)v; NSTextStorage *ts = tv.textStorage;
                if (!ts || ts.length == 0) continue;
                [tv setEditable:YES]; [ts beginEditing];
                NSString *s = ts.string;
                if ([s containsString:@"Состояние:"] && ![s containsString:@"Максимальная емкость:"] && ![s containsString:@"Максимальная ёмкость:"]) {
                    NSRange r = [s rangeOfString:@"Состояние:"];
                    if (r.location != NSNotFound) {
                        NSRange lr = [s lineRangeForRange:r];
                        NSDictionary *va = [ts attributesAtIndex:(lr.location + lr.length - 2) effectiveRange:NULL];
                        NSDictionary *ka = [ts attributesAtIndex:(lr.location + 10) effectiveRange:NULL];
                        NSMutableAttributedString *ins = [[NSMutableAttributedString alloc] initWithString:@"          Максимальная емкость:\t" attributes:ka];
                        [ins appendAttributedString:[[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"%@ %%\n", sVal(@"health", @"100")] attributes:va]];
                        [ts insertAttributedString:ins atIndex:(lr.location + lr.length)];
                    }
                }
                NSDictionary *mp = @{@"Название модели:":mn,@"Идентификатор модели:":mi,@"Чип:":@"Apple M1",@"Общее количество ядер:":@"8 (4 производительных и 4 эффективных)",@"Память:":sVal(@"ram", @"16 ГБ"),@"Серийный номер (система):":sVal(@"serial", @"000000000000"),@"Емкость:":sVal(@"storage", @"1 ТБ"),@"Ёмкость:":sVal(@"storage", @"1 ТБ"),@"Состояние блокировки активации:":@"Отключена",@"Количество циклов перезарядки:":sVal(@"cycles", @"1"),@"Состояние:":@"Обычное",@"Максимальная емкость:":[NSString stringWithFormat:@"%@ %%", sVal(@"health", @"100")],@"Максимальная ёмкость:":[NSString stringWithFormat:@"%@ %%", sVal(@"health", @"100")],@"Модель набора микросхем:":@"Apple M1"};
                for (NSString *k in mp) {
                    s = ts.string; NSRange f = [s rangeOfString:k];
                    if (f.location != NSNotFound) {
                        NSRange lr = [s lineRangeForRange:f]; NSRange tr = [[s substringWithRange:lr] rangeOfString:@"\t"];
                        if (tr.location != NSNotFound) {
                            NSUInteger vs = lr.location + tr.location + 1, ve = lr.location + lr.length - 1;
                            if (ve >= vs) [ts replaceCharactersInRange:NSMakeRange(vs, ve - vs) withString:mp[k]];
                        }
                    }
                }
                NSDictionary *rm = @{@"Имя процессора:":@[@"Чип:",@"Apple M1"],@"Версия системной прошивки:":@[@"Прошивка системы:",@"11881.140.96"]};
                for (NSString *rk in rm) {
                    s = ts.string; NSRange f = [s rangeOfString:rk];
                    if (f.location != NSNotFound) {
                        [ts replaceCharactersInRange:f withString:rm[rk][0]];
                        s = ts.string; NSRange lr = [s lineRangeForRange:NSMakeRange(f.location, [rm[rk][0] length])];
                        NSRange tr = [[s substringWithRange:lr] rangeOfString:@"\t"];
                        if (tr.location != NSNotFound) {
                            NSUInteger vs = lr.location + tr.location + 1, ve = lr.location + lr.length - 1;
                            if (ve >= vs) [ts replaceCharactersInRange:NSMakeRange(vs, ve - vs) withString:rm[rk][1]];
                        }
                    }
                }
                for (NSString *dk in @[@"Скорость процессора:",@"Количество процессоров:",@"Кэш 2-го уровня",@"Кэш 3-го уровня",@"Технология Hyper-Threading",@"Версия загрузчика ОС:",@"VRAM (динамическая",@"ID устройства:",@"ID ревизии:"]) {
                    s = ts.string; NSRange r = [s rangeOfString:dk];
                    while (r.location != NSNotFound) { [ts deleteCharactersInRange:[s lineRangeForRange:r]]; s = ts.string; r = [s rangeOfString:dk]; }
                }
                [ts endEditing]; [tv setEditable:NO];
            }
        }
    }
}


static void patchAbout(void) {
    NSArray *wins = [NSApp windows];
    if (wins.count == 0) return;
    NSView *root = [wins firstObject] ? [(NSWindow *)[wins firstObject] contentView] : nil;
    if (!root) return;

    struct statvfs st;
    NSString *finalText = @"Свободно 965,00 ГБ из 1 ТБ";
    if (statvfs("/", &st) == 0) {
        double used = MAX(0.0, (((double)st.f_blocks - (double)st.f_bavail) * (double)st.f_frsize) / 1e9);
        NSString *num = [[NSString stringWithFormat:@"%.2f", MAX(0.0, 1000.0 - used)] stringByReplacingOccurrencesOfString:@"." withString:@","];
        finalText = [NSString stringWithFormat:@"Свободно %@ ГБ из 1 ТБ", num];
    }

    NSMutableArray *q = [NSMutableArray arrayWithObject:root];
    while (q.count > 0) {
        NSView *v = q.firstObject; [q removeObjectAtIndex:0];
        NSArray *subs = v.subviews; [q addObjectsFromArray:subs];
        if ((int)subs.count > 15) {
            // Проверяем, сжата ли уже карточка (190 -> 153)
            BOOL isCompacted = YES;
            for (NSView *sub in subs) {
                NSRect f = sub.frame;
                if (f.origin.y >= 200.0 && f.origin.y <= 210.0 && fabs(f.size.height - 190.0) < 2.0) {
                    isCompacted = NO;
                    break;
                }
            }

            if (!isCompacted) {
                // 1. Скрываем строку Графика (y: 278..318), пока она ещё на своём исходном месте
                for (NSView *sub in subs) {
                    NSInteger tg = [sub respondsToSelector:@selector(tag)] ? [(id)sub tag] : 0;
                    if (tg == 554433 || tg == 776655 || tg == 998877) continue;
                    NSRect f = sub.frame;
                    if (f.origin.y >= 278.0 && f.origin.y <= 318.0 && f.size.height > 2.0 && f.size.height < 45.0) {
                        sub.hidden = YES;
                    }
                }
                // 2. Сдвигаем всё ниже 325.0 вверх на 37px ОДИН РАЗ и сжимаем высоту карточки (190 -> 153, 184 -> 147)
                for (NSView *sub in subs) {
                    NSInteger tg = [sub respondsToSelector:@selector(tag)] ? [(id)sub tag] : 0;
                    if (tg == 554433 || tg == 776655 || tg == 998877) continue;
                    NSRect f = sub.frame;
                    if (f.origin.y >= 325.0) {
                        [sub setFrameOrigin:NSMakePoint(f.origin.x, f.origin.y - 37.0)];
                    } else if (f.origin.y >= 200.0 && f.origin.y <= 210.0 && (fabs(f.size.height - 190.0) < 2.0 || fabs(f.size.height - 184.0) < 2.0)) {
                        [sub setFrameSize:NSMakeSize(f.size.width, f.size.height - 37.0)];
                    }
                }
            }

            for (NSView *sub in subs) {
                NSInteger tg = [sub respondsToSelector:@selector(tag)] ? [(id)sub tag] : 0;
                if (tg == 554433 || tg == 776655 || tg == 998877) continue;
                NSRect f = sub.frame;
                if (f.origin.y >= 248.0 && f.origin.y <= 262.0 && f.origin.x < 120.0 && f.size.height > 5.0) sub.hidden = YES;
            }
            BOOL chipDone = NO;
            for (NSView *s in subs) if ([s respondsToSelector:@selector(tag)] && [(id)s tag] == 554433) { chipDone = YES; break; }
            if (!chipDone) {
                NSTextField *clbl = [NSTextField labelWithString:@"Чип"];
                clbl.tag = 554433; clbl.translatesAutoresizingMaskIntoConstraints = NO;
                clbl.font = [NSFont systemFontOfSize:13.6]; clbl.textColor = [NSColor labelColor];
                [v addSubview:clbl];
                [[clbl.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:30.0] setActive:YES];
                [[clbl.topAnchor constraintEqualToAnchor:v.topAnchor constant:254.0] setActive:YES];
            }
            // 3. Скрываем правое значение Памяти (y: 288..295, x > 380) и ставим "8 ГБ" на y = 291.0
            for (NSView *sub in subs) {
                NSInteger tg = [sub respondsToSelector:@selector(tag)] ? [(id)sub tag] : 0;
                if (tg == 554433 || tg == 776655 || tg == 998877) continue;
                NSRect f = sub.frame;
                if (f.origin.y >= 288.0 && f.origin.y <= 295.0 && f.origin.x > 380.0 && f.size.width > 110.0) {
                    sub.hidden = YES;
                }
            }
            BOOL ramDone = NO;
            for (NSView *s in subs) {
                if ([s respondsToSelector:@selector(tag)] && [(id)s tag] == 776655) { ramDone = YES; break; }
            }
            if (!ramDone) {
                NSTextField *rlbl = [NSTextField labelWithString:sVal(@"ram", @"16 ГБ")];
                rlbl.tag = 776655;
                rlbl.translatesAutoresizingMaskIntoConstraints = NO;
                rlbl.font = [NSFont systemFontOfSize:13.0]; rlbl.textColor = [NSColor colorWithRed:0.53 green:0.53 blue:0.55 alpha:1.0];
                [v addSubview:rlbl];
                [[rlbl.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-30.0] setActive:YES];
                [[rlbl.topAnchor constraintEqualToAnchor:v.topAnchor constant:291.0] setActive:YES];
                [v setNeedsDisplay:YES];
            }

            for(NSView *sub in subs){NSRect f=sub.frame;if(f.origin.y>=324.0&&f.origin.y<=333.0&&f.origin.x>360.0&&f.size.width>90.0&&sub.tag!=887766)sub.hidden=YES;} NSTextField *sl=nil;for(NSView *x in subs)if([x respondsToSelector:@selector(tag)]&&[(id)x tag]==887766)sl=(NSTextField*)x;if(!sl){sl=[NSTextField labelWithString:sVal(@"serial",@"000000000000")];sl.tag=887766;sl.translatesAutoresizingMaskIntoConstraints=NO;sl.font=[NSFont systemFontOfSize:13.0];sl.textColor=[NSColor colorWithRed:0.53 green:0.53 blue:0.55 alpha:1.0];[v addSubview:sl];[[sl.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-30.0]setActive:YES];[[sl.topAnchor constraintEqualToAnchor:v.topAnchor constant:328.0]setActive:YES];}else sl.stringValue=sVal(@"serial",@"000000000000");
            // 4. Скрываем старое Хранилище (y: 680..730, x: 330..350) и ставим "1 ТБ" на y = 648.0
            CGFloat ssdTop = 659.0;
            for (NSView *sub in subs) {
                NSInteger tg = [sub respondsToSelector:@selector(tag)] ? [(id)sub tag] : 0;
                if (tg == 554433 || tg == 776655 || tg == 998877) continue;
                NSRect f = sub.frame;
                if (f.origin.x >= 310.0 && f.origin.y >= 635.0 && f.origin.y <= 730.0 && f.size.width > 130.0 && f.size.height < 25.0) {
                    sub.hidden = YES;
                    ssdTop = v.isFlipped ? f.origin.y : (v.frame.size.height - f.origin.y - f.size.height);
                }
            }
            BOOL storageDone = NO;
            for (NSView *s in subs) {
                if ([s respondsToSelector:@selector(tag)] && [(id)s tag] == 998877) { storageDone = YES; break; }
            }
            if (!storageDone) {
                NSString *ssdChoice = sVal(@"storage", @"1 ТБ"); NSString *ssdTxt = [ssdChoice isEqualToString:@"256 ГБ"] ? @"Свободно 224,18 ГБ из 256 ГБ" : ([ssdChoice isEqualToString:@"512 ГБ"] ? @"Свободно 475,40 ГБ из 512 ГБ" : @"Свободно 963,06 ГБ из 1 ТБ"); NSTextField *lbl = [NSTextField labelWithString:ssdTxt];
                lbl.tag = 998877; lbl.translatesAutoresizingMaskIntoConstraints = NO;
                lbl.font = [NSFont systemFontOfSize:13.0]; lbl.textColor = [NSColor colorWithRed:0.53 green:0.53 blue:0.55 alpha:1.0];
                [v addSubview:lbl];
                [[lbl.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-30.0] setActive:YES];
                [[lbl.topAnchor constraintEqualToAnchor:v.topAnchor constant:ssdTop] setActive:YES];
                [v setNeedsDisplay:YES];
            }
            break;
        }
    }
}

__attribute__((constructor)) static void init_m1(void) {
    NSString *pn = [[NSProcessInfo processInfo] processName];
    if (![pn isEqualToString:@"AboutExtension"] && ![pn isEqualToString:@"System Information"]) return;
    NSString *p = [[NSProcessInfo processInfo] processName];
    if ([p isEqualToString:@"AboutExtension"]) {
        install_asi_hooks();
        install_str_swizzle();
        dispatch_async(dispatch_get_main_queue(), ^{
            patchAbout();
            [NSTimer scheduledTimerWithTimeInterval:0.4 repeats:YES block:^(NSTimer *t) { patchAbout(); }];
        });
    } else if ([p isEqualToString:@"System Information"]) {
        Method wm1 = class_getInstanceMethod([NSWindow class], @selector(makeKeyAndOrderFront:));
        Method wm2 = class_getInstanceMethod([NSWindow class], @selector(m1_makeKeyAndOrderFront:));
        if (wm1 && wm2) method_exchangeImplementations(wm1, wm2);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25*NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ patchSysInfo(); });
        [[NSNotificationCenter defaultCenter] addObserverForName:@"NSTextStorageDidProcessEditingNotification" object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) {
            static BOOL lock = NO; if (lock) return; lock = YES; patchSysInfo(); lock = NO;
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:@"NSOutlineViewSelectionDidChangeNotification" object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05*NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ patchSysInfo(); });
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25*NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ patchSysInfo(); });
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:@"NSWindowDidUpdateNotification" object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.001*NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ patchSysInfo(); });
        }];
    }
}
