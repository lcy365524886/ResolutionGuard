#import "RGResolution.h"
#import "RGLogger.h"
#import <spawn.h>
#import <sys/sysctl.h>
#import <sys/types.h>
#import <removefile.h>
#import <unistd.h>
#import <stdlib.h>
#import <strings.h>
#import <string.h>
#import <signal.h>
#import <errno.h>

// libproc.h 未在 iOS SDK 头文件中暴露，这里直接声明原型（符号由系统库提供）。
#ifndef PROC_ALL_PIDS
#define PROC_ALL_PIDS 1
#endif
extern int proc_listpids(uint32_t type, uint32_t typeinfo, void *buffer, int buffersize);
extern int proc_pidpath(pid_t pid, void *buffer, uint32_t buffersize);

#define RGErrorDomain @"com.lcy.resolutionguard.error"
#define PROC_PIDPATHINFO_MAXSIZE (4 * MAXPATHLEN)

static NSString *const kPreferencesPath =
    @"/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist";

@interface RGResolution ()
+ (pid_t)pidOfProcess:(const char *)targetPath;
+ (int)runRootCommand:(NSString *)launch args:(NSArray *)args;
+ (void)reloadDisplayStack;
@end

@implementation RGResolution

+ (NSString *)preferencesPath {
    return kPreferencesPath;
}

+ (BOOL)isValidDimension:(NSInteger)value {
    return value > 99 && value < 10000;
}

+ (BOOL)writePlistHeight:(NSInteger)height width:(NSInteger)width error:(NSError **)error {
    if (![self isValidDimension:height] || ![self isValidDimension:width]) {
        RGLog(@"writePlist rejected: invalid %ldx%ld", (long)height, (long)width);
        if (error) *error = [NSError errorWithDomain:RGErrorDomain code:1
            userInfo:@{NSLocalizedDescriptionKey:@"分辨率数值非法（需 100–9999）"}];
        return NO;
    }
    removefile(kPreferencesPath.fileSystemRepresentation, NULL, REMOVEFILE_RECURSIVE);

    NSDictionary *dict = @{@"canvas_height": @(height), @"canvas_width": @(width)};
    BOOL ok = [dict writeToFile:kPreferencesPath atomically:NO];
    RGLog(@"write plist -> %d (%ldx%ld)", ok, (long)height, (long)width);
    if (!ok) {
        if (error) *error = [NSError errorWithDomain:RGErrorDomain code:2
            userInfo:@{NSLocalizedDescriptionKey:@"写入分辨率配置失败"}];
        return NO;
    }
    int chownRc = lchown(kPreferencesPath.fileSystemRepresentation, 501, 501);
    RGLog(@"lchown rc=%d errno=%d", chownRc, errno);
    return YES;
}

+ (BOOL)applyHeight:(NSInteger)height width:(NSInteger)width error:(NSError **)error {
    BOOL ok = [self writePlistHeight:height width:width error:error];
    if (ok) {
        [self reloadDisplayStack];
    }
    return ok;
}

+ (BOOL)restoreOriginalWithError:(NSError **)error {
    removefile(kPreferencesPath.fileSystemRepresentation, NULL, REMOVEFILE_RECURSIVE);
    RGLog(@"restoreOriginal: plist removed");
    [self reloadDisplayStack];
    return YES;
}

#pragma mark - 内部

+ (void)reloadDisplayStack {
    // 清偏好缓存 -> 等待 -> 重启 backboardd（带动 SpringBoard 重载）
    int cfpRc = [self runRootCommand:@"/usr/bin/killall" args:@[@"-9", @"cfprefsd"]];
    RGLog(@"kill cfprefsd rc=%d", cfpRc);
    sleep(1);
    pid_t backboardd = [self pidOfProcess:"/usr/libexec/backboardd"];
    RGLog(@"backboardd pid=%d", backboardd);
    if (backboardd > 0) {
        int kr = kill(backboardd, SIGTERM);
        RGLog(@"kill backboardd rc=%d errno=%d", kr, errno);
    } else {
        int kb = [self runRootCommand:@"/usr/bin/killall" args:@[@"-9", @"backboardd"]];
        RGLog(@"killall backboardd rc=%d", kb);
    }
}

+ (int)runRootCommand:(NSString *)launch args:(NSArray *)args {
    NSMutableArray *argM = args.mutableCopy ?: [NSMutableArray new];
    [argM insertObject:launch atIndex:0];
    int n = (int)argM.count;
    char **cargs = malloc((n + 1) * sizeof(char *));
    for (int i = 0; i < n; i++) cargs[i] = strdup([(NSString *)argM[i] UTF8String]);
    cargs[n] = NULL;

    posix_spawnattr_t attr;
    posix_spawnattr_init(&attr);
    pid_t pid = 0;
    int spawnErr = posix_spawn(&pid, launch.UTF8String, NULL, &attr, (char *const *)cargs, NULL);
    posix_spawnattr_destroy(&attr);

    if (spawnErr != 0) {
        for (int i = 0; i < n; i++) free(cargs[i]);
        free(cargs);
        return spawnErr;
    }

    int status = 0;
    waitpid(pid, &status, 0);
    for (int i = 0; i < n; i++) free(cargs[i]);
    free(cargs);
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

+ (pid_t)pidOfProcess:(const char *)targetPath {
    char real[PROC_PIDPATHINFO_MAXSIZE];
    bzero(real, sizeof(real));
    if (!realpath(targetPath, real)) return 0;

    int count = proc_listpids(PROC_ALL_PIDS, 0, NULL, 0);
    if (count <= 0) return 0;

    size_t bytes = (size_t)count * sizeof(pid_t);
    pid_t *pids = malloc(bytes);
    if (!pids) return 0;
    bzero(pids, bytes);
    int filled = proc_listpids(PROC_ALL_PIDS, 0, pids, (int)bytes);
    if (filled < 0) { free(pids); return 0; }

    pid_t found = 0;
    for (int i = 0; i < count && found == 0; i++) {
        if (pids[i] == 0) continue;
        char path[PROC_PIDPATHINFO_MAXSIZE];
        bzero(path, sizeof(path));
        if (proc_pidpath(pids[i], path, sizeof(path)) > 0 && strcmp(path, real) == 0) {
            found = pids[i];
        }
    }
    free(pids);
    return found;
}

@end
