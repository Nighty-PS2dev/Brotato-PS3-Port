#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <malloc.h>
#include <ppu-types.h>
#include <rsx/rsx.h>
#include <sysutil/video.h>

#include "rsxutil.h"

#define GCM_LABEL_INDEX 255

gcmContextData *context = NULL;
u32 curr_fb = 0;
static u32 first_fb = 1;
u32 display_width = 0;
u32 display_height = 0;
static u32 depth_pitch = 0;
static u32 depth_offset = 0;
static u32 *depth_buffer = NULL;
u32 color_pitch = 0;
static u32 color_offset[2];
u32 *color_buffer[2];
static u32 label_value = 1;

static void waitFinish(void)
{
	rsxSetWriteBackendLabel(context, GCM_LABEL_INDEX, label_value);
	rsxFlushBuffer(context);
	while (*(volatile u32 *)gcmGetLabelAddress(GCM_LABEL_INDEX) != label_value)
		usleep(30);
	++label_value;
}

static void waitRSXIdle(void)
{
	rsxSetWriteBackendLabel(context, GCM_LABEL_INDEX, label_value);
	rsxSetWaitLabel(context, GCM_LABEL_INDEX, label_value);
	++label_value;
	waitFinish();
}

void setRenderTarget(u32 index)
{
	gcmSurface sf;
	memset(&sf, 0, sizeof(sf));
	sf.colorFormat = GCM_TF_COLOR_X8R8G8B8;
	sf.colorTarget = GCM_TF_TARGET_0;
	sf.colorLocation[0] = GCM_LOCATION_RSX;
	sf.colorOffset[0] = color_offset[index];
	sf.colorPitch[0] = color_pitch;
	sf.colorLocation[1] = GCM_LOCATION_RSX;
	sf.colorLocation[2] = GCM_LOCATION_RSX;
	sf.colorLocation[3] = GCM_LOCATION_RSX;
	sf.colorPitch[1] = 64;
	sf.colorPitch[2] = 64;
	sf.colorPitch[3] = 64;
	sf.depthFormat = GCM_TF_ZETA_Z16;
	sf.depthLocation = GCM_LOCATION_RSX;
	sf.depthOffset = depth_offset;
	sf.depthPitch = depth_pitch;
	sf.type = GCM_TF_TYPE_LINEAR;
	sf.antiAlias = GCM_TF_CENTER_1;
	sf.width = display_width;
	sf.height = display_height;
	rsxSetSurface(context, &sf);
}

void init_screen(void *host_addr, u32 size)
{
	context = rsxInit(CB_SIZE, size, host_addr);

	videoState state;
	videoGetState(0, 0, &state);
	videoResolution res;
	s32 resolution = VIDEO_RESOLUTION_720;
	if (videoGetResolution(resolution, &res) != 0) {
		resolution = state.displayMode.resolution;
		videoGetResolution(resolution, &res);
	}

	videoConfiguration vconfig;
	memset(&vconfig, 0, sizeof(vconfig));
	vconfig.resolution = resolution;
	vconfig.format = VIDEO_BUFFER_FORMAT_XRGB;
	vconfig.pitch = res.width * sizeof(u32);
	waitRSXIdle();
	videoConfigure(0, &vconfig, NULL, 0);

	gcmSetFlipMode(GCM_FLIP_VSYNC);
	display_width = res.width;
	display_height = res.height;
	color_pitch = display_width * sizeof(u32);
	color_buffer[0] = (u32 *)rsxMemalign(64, display_height * color_pitch);
	color_buffer[1] = (u32 *)rsxMemalign(64, display_height * color_pitch);
	rsxAddressToOffset(color_buffer[0], &color_offset[0]);
	rsxAddressToOffset(color_buffer[1], &color_offset[1]);
	gcmSetDisplayBuffer(0, color_offset[0], color_pitch, display_width, display_height);
	gcmSetDisplayBuffer(1, color_offset[1], color_pitch, display_width, display_height);

	depth_pitch = display_width * sizeof(u32);
	depth_buffer = (u32 *)rsxMemalign(64, display_height * depth_pitch * 2);
	rsxAddressToOffset(depth_buffer, &depth_offset);
	setRenderTarget(curr_fb);
}

void flip(void)
{
	if (!first_fb) {
		while (gcmGetFlipStatus() != 0)
			usleep(200);
		gcmResetFlipStatus();
	}
	else {
		gcmResetFlipStatus();
	}
	gcmSetFlip(context, curr_fb);
	rsxFlushBuffer(context);
	gcmSetWaitFlip(context);
	curr_fb ^= 1;
	setRenderTarget(curr_fb);
	first_fb = 0;
}
