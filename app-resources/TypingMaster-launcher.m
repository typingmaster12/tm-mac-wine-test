#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>
#import <libproc.h>

// Native launcher for the Wine-hosted TypingMaster.exe (experimental,
// alternative to the plain-bash CFBundleExecutable).
//
// Why this exists: CFBundleExecutable pointing straight at a bash script
// never properly registers as an application with the window server, so
// its spawned Wine window never comes to the foreground on launch - it
// opens behind whatever app you clicked from. Confirmed by testing:
// NSRunningApplication.activate() silently no-ops when called from a
// process that itself was never a real NSApplication (no run loop, never
// registered). Wrapping the exact same launch in a genuine NSApplication
// (accessory activation policy - no Dock icon, no menu bar of its own)
// makes plain activate() work correctly.
//
// Single-instance handling: a second double-click while TypingMaster is
// already running must bring the EXISTING window forward, not spawn a
// second Wine process pointed at the same WINEPREFIX (which doesn't work
// - the prefix is single-instance by nature) and not do nothing. We track
// the running instance by scanning for its process name directly (see
// findRunningWineInstance below) rather than a lock file, so a stale lock
// file left behind by a crash can never block a fresh launch.
//
// Confirmed via `ps aux` on a real test build (run #41) that matching by
// executable PATH (the previous approach) was wrong: Wine runs the actual
// windowed TypingMaster.exe as its own separate child process, and `ps`
// shows its path rewritten to a Windows-style path like
// ":\Program Files\TypingMaster\TypingMaster.exe" - never a macOS path
// under our app bundle's wine/ directory at all. So the previous
// path-prefix match (whether against the launcher's own bundle or
// anything else) was silently finding the wrong process - or none -
// regardless of how the activation polling itself was written, which is
// why every earlier version of this file's window-activation logic
// appeared to do nothing on a real signed/notarized install. Matching by
// process NAME ("TypingMaster.exe") instead is robust to Wine's process
// hierarchy and argv[0] rewriting.
static pid_t findRunningWineInstancePid(void) {
    int bufSize = proc_listallpids(NULL, 0);
    if (bufSize <= 0) return -1;
    NSMutableData *buf = [NSMutableData dataWithLength:(NSUInteger)bufSize * sizeof(pid_t) * 2];
    int count = proc_listallpids(buf.mutableBytes, (int)buf.length);
    pid_t *pids = (pid_t *)buf.mutableBytes;
    for (int i = 0; i < count; i++) {
        pid_t pid = pids[i];
        if (pid <= 0) continue;
        char name[2 * MAXCOMLEN] = {0};
        if (proc_name(pid, name, sizeof(name)) > 0) {
            NSString *procName = [NSString stringWithUTF8String:name];
            if ([procName caseInsensitiveCompare:@"TypingMaster.exe"] == NSOrderedSame) {
                return pid;
            }
        }
    }
    return -1;
}

// A matching process (wineserver, or the wine helper) can exist seconds
// before winemac.drv actually creates the visible window - activating the
// moment the PROCESS appears is too early and wastes the one activation
// attempt on nothing. Check for actual on-screen windows owned by that pid
// instead, so we only activate once there's something to bring forward.
// Returns the set of that pid's current on-screen window numbers (by
// kCGWindowNumber), so the caller can tell a genuinely NEW window (e.g. the
// real app window replacing an earlier "please wait" dialog) from one
// already seen - TypingMaster's first-run setup can show a please-wait
// dialog within a second or two, then take 1-2 more minutes before the
// actual app window appears, so "a window exists" is not the same question
// as "the window we care about exists".
static NSSet<NSNumber *> *onScreenWindowNumbers(pid_t pid) {
    CFArrayRef windows = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID);
    if (!windows) return [NSSet set];
    NSMutableSet<NSNumber *> *numbers = [NSMutableSet set];
    CFIndex count = CFArrayGetCount(windows);
    for (CFIndex i = 0; i < count; i++) {
        NSDictionary *info = (__bridge NSDictionary *)CFArrayGetValueAtIndex(windows, i);
        if ([info[(id)kCGWindowOwnerPID] intValue] == pid) {
            [numbers addObject:info[(id)kCGWindowNumber]];
        }
    }
    CFRelease(windows);
    return numbers;
}

@interface LauncherDelegate : NSObject <NSApplicationDelegate>
@end

@implementation LauncherDelegate {
    NSString *_scriptPath;
    NSTask *_task;
    NSSet<NSNumber *> *_seenWindowNumbers;
}

- (instancetype)initWithScriptPath:(NSString *)scriptPath {
    self = [super init];
    _scriptPath = scriptPath;
    _seenWindowNumbers = [NSSet set];
    return self;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    // Case 1: TypingMaster is already running (user double-clicked the
    // icon again, or clicked it while the window is just hidden/behind
    // something). Bring the existing window forward and quit - do not
    // launch a second Wine process against the same prefix.
    pid_t existingPid = findRunningWineInstancePid();
    NSRunningApplication *existing = existingPid > 0 ? [NSRunningApplication runningApplicationWithProcessIdentifier:existingPid] : nil;
    if (existing) {
        [existing activateWithOptions:NSApplicationActivateAllWindows];
        [NSApp terminate:nil];
        return;
    }

    // Case 2: first launch. Start it, then watch for its window(s) to
    // appear and activate each genuinely new one as it shows up (see
    // below) - but never re-activate on a window already seen, so this
    // doesn't steal focus back if the user deliberately switches to
    // another app while TypingMaster is loading.
    _task = [[NSTask alloc] init];
    _task.executableURL = [NSURL fileURLWithPath:@"/bin/bash"];
    _task.arguments = @[_scriptPath];
    _task.terminationHandler = ^(NSTask *task) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [NSApp terminate:nil];
        });
    };

    NSError *error = nil;
    if (![_task launchAndReturnError:&error]) {
        [NSApp terminate:nil];
        return;
    }

    // Give the first-run setup (font registry tweaks, dialog, install
    // copy) room to take a while; keep checking for up to 5 minutes.
    // Re-activate whenever a window we haven't seen before shows up, not
    // just the first time any window appears: TypingMaster's first run can
    // show a "please wait" dialog within a second or two, then take 1-2
    // more minutes before the real app window appears as a SEPARATE
    // window. Activating once for the please-wait dialog and then never
    // again left the real window stuck behind whatever app you clicked
    // from - exactly what was seen testing the previous one-shot version.
    __block int elapsed = 0;
    [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *timer) {
        elapsed++;
        if (elapsed > 600) {
            [timer invalidate];
            return;
        }
        pid_t pid = findRunningWineInstancePid();
        if (pid <= 0) return;
        NSRunningApplication *app = [NSRunningApplication runningApplicationWithProcessIdentifier:pid];
        if (!app) return;
        NSSet<NSNumber *> *current = onScreenWindowNumbers(pid);
        if (current.count == 0) return;
        BOOL hasNewWindow = NO;
        for (NSNumber *num in current) {
            if (![self->_seenWindowNumbers containsObject:num]) {
                hasNewWindow = YES;
                break;
            }
        }
        self->_seenWindowNumbers = current;
        if (hasNewWindow) {
            [app activateWithOptions:NSApplicationActivateAllWindows];
        }
    }];
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
        NSString *scriptPath = [bundlePath stringByAppendingPathComponent:@"Contents/Resources/TypingMaster-run.sh"];

        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        LauncherDelegate *delegate = [[LauncherDelegate alloc] initWithScriptPath:scriptPath];
        app.delegate = delegate;
        [app run];
        return 0;
    }
}
