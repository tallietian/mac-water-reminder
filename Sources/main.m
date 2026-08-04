#import <Cocoa/Cocoa.h>

@interface WRAppDelegate : NSObject <NSApplicationDelegate>
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        (void)argc;
        (void)argv;
        NSApplication *application = NSApplication.sharedApplication;
        WRAppDelegate *delegate = [[WRAppDelegate alloc] init];
        application.delegate = delegate;
        [application setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [application run];
    }
    return 0;
}
