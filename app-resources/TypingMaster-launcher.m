#import <Cocoa/Cocoa.h>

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
// the running instance via NSRunningApplication (keyed by our own bundle's
// wine executable path) rather than a lock file, so a stale lock file left
// behind by a crash can never block a fresh launch.

static NSRunningApplication *findRunningWineInstance(NSString *wineDirPrefix) {
    for (NSRunningApplication *app in [[NSWorkspace sharedWorkspace] runningApplications]) {
        NSString *execPath = app.executableURL.path;
        if (execPath && [execPath hasPrefix:wineDirPrefix] && !app.terminated) {
            return app;
        }
    }
    return nil;
}

@interface LauncherDelegate : NSObject <NSApplicationDelegate>
@end

@implementation LauncherDelegate {
    NSString *_scriptPath;
    NSString *_wineDirPrefix;
    NSTask *_task;
    BOOL _activatedOnce;
}

- (instancetype)initWithScriptPath:(NSString *)scriptPath wineDirPrefix:(NSString *)wineDirPrefix {
    self = [super init];
    _scriptPath = scriptPath;
    _wineDirPrefix = wineDirPrefix;
    _activatedOnce = NO;
    return self;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    // Case 1: TypingMaster is already running (user double-clicked the
    // icon again, or clicked it while the window is just hidden/behind
    // something). Bring the existing window forward and quit - do not
    // launch a second Wine process against the same prefix.
    NSRunningApplication *existing = findRunningWineInstance(_wineDirPrefix);
    if (existing) {
        [existing activateWithOptions:NSApplicationActivateAllWindows];
        [NSApp terminate:nil];
        return;
    }

    // Case 2: first launch. Start it, then watch for its window to
    // appear and activate it exactly once (not repeatedly - continuing
    // to force activation after that would steal focus back if the user
    // deliberately switches to another app while TypingMaster is loading).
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
    // copy) room to take a while; keep checking for the window for up to
    // 5 minutes, but stop checking (not stop running) the moment it's
    // been activated once.
    __block int elapsed = 0;
    [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *timer) {
        elapsed++;
        if (self->_activatedOnce || elapsed > 600) {
            [timer invalidate];
            return;
        }
        NSRunningApplication *app = findRunningWineInstance(self->_wineDirPrefix);
        if (app) {
            [app activateWithOptions:NSApplicationActivateAllWindows];
            self->_activatedOnce = YES;
            [timer invalidate];
        }
    }];
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
        NSString *scriptPath = [bundlePath stringByAppendingPathComponent:@"Contents/Resources/TypingMaster-run.sh"];
        NSString *wineDirPrefix = [bundlePath stringByAppendingPathComponent:@"Contents/Resources/wine"];

        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        LauncherDelegate *delegate = [[LauncherDelegate alloc] initWithScriptPath:scriptPath wineDirPrefix:wineDirPrefix];
        app.delegate = delegate;
        [app run];
        return 0;
    }
}
