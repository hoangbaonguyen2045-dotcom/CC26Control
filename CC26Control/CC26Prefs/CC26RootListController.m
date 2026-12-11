#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <roothide.h>
#import <spawn.h>

@interface CC26RootListController : PSListController
@end

@implementation CC26RootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (void)resetLayout:(id)sender {
    NSString *layoutPath = jbroot(@"/var/mobile/Library/Preferences/com.cc26.control.layout.plist");
    [[NSFileManager defaultManager] removeItemAtPath:layoutPath error:nil];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFSTR("com.cc26.control/ReloadPrefs"), NULL, NULL, YES);
}

- (void)respring:(id)sender {
    pid_t pid;
    const char *sbreload = jbroot("/usr/bin/sbreload");
    const char *args[] = { sbreload, NULL };
    posix_spawn(&pid, sbreload, NULL, NULL, (char *const *)args, NULL);
}

@end
