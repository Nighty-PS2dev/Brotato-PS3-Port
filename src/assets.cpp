#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <pngdec/pngdec.h>
#include <sysmodule/sysmodule.h>

#include "assets.h"

GameAssets gameAssets;
static int pngModuleLoaded = 0;

static int loadTexture(TextureAsset *texture, const char *relativePath)
{
	char path[256];
	pngData decoded;
	memset(texture, 0, sizeof(*texture));
	memset(&decoded, 0, sizeof(decoded));

	snprintf(path, sizeof(path), "/app_home/assets/base/%s", relativePath);
	s32 result = pngLoadFromFile(path, &decoded);
	if (result != 0 || !decoded.bmp_out) {
		snprintf(path, sizeof(path), "/dev_hdd0/game/BRTATO001/USRDIR/assets/base/%s", relativePath);
		memset(&decoded, 0, sizeof(decoded));
		result = pngLoadFromFile(path, &decoded);
	}
	if (result != 0 || !decoded.bmp_out || !decoded.width || !decoded.height) return 0;

	texture->argb = (u32 *)decoded.bmp_out;
	texture->width = decoded.width;
	texture->height = decoded.height;
	texture->pitch = decoded.pitch;
	return 1;
}

int loadGameAssets(void)
{
	memset(&gameAssets, 0, sizeof(gameAssets));
	s32 result = sysModuleLoad(SYSMODULE_PNGDEC);
	if (result != SYSMODULE_OK && result != SYSMODULE_LOADED) return 0;
	pngModuleLoaded = 1;

	loadTexture(&gameAssets.playerBody, "player/potato.png");
	loadTexture(&gameAssets.playerLegs, "player/legs.png");
	loadTexture(&gameAssets.playerHighlight, "player/highlight.png");
	loadTexture(&gameAssets.babyAlien, "enemy/baby_alien.png");
	loadTexture(&gameAssets.chaser, "enemy/chaser.png");
	loadTexture(&gameAssets.bruiser, "enemy/bruiser.png");
	loadTexture(&gameAssets.pistol, "weapon/pistol.png");
	loadTexture(&gameAssets.bullets[0], "projectiles/bullet_0000.png");
	loadTexture(&gameAssets.bullets[1], "projectiles/bullet_0001.png");
	loadTexture(&gameAssets.materialHud, "items/material_ui.png");
	loadTexture(&gameAssets.titleBackground, "title/background_720p.png");
	loadTexture(&gameAssets.titleLogo, "title/logo.png");
	loadTexture(&gameAssets.crossButton, "ui/key_ps_cross.png");
	loadTexture(&gameAssets.circleButton, "ui/key_ps_circle.png");
	loadTexture(&gameAssets.shopBackground, "shop/crash_zone_background.png");
	loadTexture(&gameAssets.shopItems[0], "shop/coffee.png");
	loadTexture(&gameAssets.shopItems[1], "shop/helmet.png");
	loadTexture(&gameAssets.shopItems[2], "shop/cake.png");
	for (int i = 0; i < 11; ++i) {
		char relativePath[48];
		snprintf(relativePath, sizeof(relativePath), "items/material_%04d.png", i);
		loadTexture(&gameAssets.materials[i], relativePath);
	}
	return gameAssets.playerBody.argb != NULL && gameAssets.babyAlien.argb != NULL;
}

static void releaseTexture(TextureAsset *texture)
{
	if (texture->argb) free(texture->argb);
	memset(texture, 0, sizeof(*texture));
}

void unloadGameAssets(void)
{
	releaseTexture(&gameAssets.playerBody);
	releaseTexture(&gameAssets.playerLegs);
	releaseTexture(&gameAssets.playerHighlight);
	releaseTexture(&gameAssets.babyAlien);
	releaseTexture(&gameAssets.chaser);
	releaseTexture(&gameAssets.bruiser);
	releaseTexture(&gameAssets.pistol);
	releaseTexture(&gameAssets.bullets[0]);
	releaseTexture(&gameAssets.bullets[1]);
	for (int i = 0; i < 11; ++i) releaseTexture(&gameAssets.materials[i]);
	releaseTexture(&gameAssets.materialHud);
	releaseTexture(&gameAssets.titleBackground);
	releaseTexture(&gameAssets.titleLogo);
	releaseTexture(&gameAssets.crossButton);
	releaseTexture(&gameAssets.circleButton);
	releaseTexture(&gameAssets.shopBackground);
	for (int i = 0; i < 3; ++i) releaseTexture(&gameAssets.shopItems[i]);
	if (pngModuleLoaded) {
		sysModuleUnload(SYSMODULE_PNGDEC);
		pngModuleLoaded = 0;
	}
}
