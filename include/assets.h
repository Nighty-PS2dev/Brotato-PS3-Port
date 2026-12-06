#ifndef BROTATO_ASSETS_H
#define BROTATO_ASSETS_H

#include <ppu-types.h>

struct TextureAsset {
	u32 *argb;
	u32 width;
	u32 height;
	u32 pitch;
};

struct GameAssets {
	TextureAsset playerBody;
	TextureAsset playerLegs;
	TextureAsset playerHighlight;
	TextureAsset babyAlien;
	TextureAsset chaser;
	TextureAsset bruiser;
	TextureAsset pistol;
	TextureAsset bullets[2];
	TextureAsset materials[11];
	TextureAsset materialHud;
	TextureAsset titleBackground;
	TextureAsset titleLogo;
	TextureAsset crossButton;
	TextureAsset circleButton;
	TextureAsset shopBackground;
	TextureAsset shopItems[3];
};

extern GameAssets gameAssets;

int loadGameAssets(void);
void unloadGameAssets(void);

#endif
