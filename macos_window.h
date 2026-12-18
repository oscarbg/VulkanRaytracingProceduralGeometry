#pragma once

#include <vulkan/vulkan.h>
#include <stdint.h>
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

void* macosCreateWindowAndMetalLayer(const char* title, uint32_t width, uint32_t height, bool vsync);
VkSurfaceKHR macosCreateMetalSurface(VkInstance instance, void* metalLayer);
bool macosPollEvents(void);
void macosDestroyWindow(void);

#ifdef __cplusplus
}
#endif
