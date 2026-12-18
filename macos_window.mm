#import <Cocoa/Cocoa.h>
#import <QuartzCore/CAMetalLayer.h>
#define VK_NO_PROTOTYPES
#define VK_USE_PLATFORM_METAL_EXT
#include "vulkanhelper.hxx"
//#include <vulkan/vulkan.h>
//#include <vulkan/vulkan_metal.h>
#include "macos_window.h"

@interface MacOSAppDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property (assign) BOOL running;
@end

@implementation MacOSAppDelegate
- (instancetype)init {
    self = [super init];
    if (self) { _running = YES; }
    return self;
}
- (void)windowWillClose:(NSNotification *)notification {
    _running = NO;
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}
@end

static NSWindow* g_window = nil;
static MacOSAppDelegate* g_appDelegate = nil;

extern "C" void* macosCreateWindowAndMetalLayer(const char* title, uint32_t width, uint32_t height, bool vsync) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];

        g_appDelegate = [[MacOSAppDelegate alloc] init];
        [NSApp setDelegate:g_appDelegate];

        NSRect frame = NSMakeRect(0, 0, width, height);
        NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable;
        g_window = [[NSWindow alloc] initWithContentRect:frame
                                               styleMask:style
                                                 backing:NSBackingStoreBuffered
                                                   defer:NO];
        [g_window setTitle:[NSString stringWithUTF8String:title]];
        [g_window setDelegate:g_appDelegate];
        [g_window center];

        NSView* contentView = [g_window contentView];
        [contentView setWantsLayer:YES];
        CAMetalLayer* metalLayer = [CAMetalLayer layer];
        metalLayer.contentsScale = [g_window backingScaleFactor];
        metalLayer.displaySyncEnabled = vsync ? YES : NO; //NO; // <-- Uncaps FPS (VSync OFF on macOS)
        [contentView setLayer:metalLayer];

        [g_window makeKeyAndOrderFront:nil];
        [NSApp finishLaunching];

        return (__bridge void*)metalLayer;
    }
}

extern "C" VkSurfaceKHR macosCreateMetalSurface(VkInstance instance, void* metalLayer) {
    VkMetalSurfaceCreateInfoEXT surfaceCreateInfo = {};
    surfaceCreateInfo.sType = VK_STRUCTURE_TYPE_METAL_SURFACE_CREATE_INFO_EXT;
    surfaceCreateInfo.pLayer = (__bridge CAMetalLayer*)metalLayer;

    PFN_vkCreateMetalSurfaceEXT pfnCreateMetalSurfaceEXT =
        (PFN_vkCreateMetalSurfaceEXT)vkGetInstanceProcAddr(instance, "vkCreateMetalSurfaceEXT");

    VkSurfaceKHR surface = VK_NULL_HANDLE;
    if (!pfnCreateMetalSurfaceEXT ||
        pfnCreateMetalSurfaceEXT(instance, &surfaceCreateInfo, nullptr, &surface) != VK_SUCCESS) {
        printf("vkCreateMetalSurfaceEXT failed\n");
    }
    return surface;
}

extern "C" bool macosPollEvents(void) {
    @autoreleasepool {
        NSEvent* event;
        while ((event = [NSApp nextEventMatchingMask:NSEventMaskAny
                                           untilDate:[NSDate distantPast]
                                              inMode:NSDefaultRunLoopMode
                                             dequeue:YES])) {
            [NSApp sendEvent:event];
            [NSApp updateWindows];
        }
    }
    return g_appDelegate ? [g_appDelegate running] : false;
}

extern "C" void macosDestroyWindow(void) {
    @autoreleasepool {
        if (g_window) {
            [g_window close];
            g_window = nil;
        }
        g_appDelegate = nil;
    }
}
