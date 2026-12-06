#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <malloc.h>
#include <math.h>
#include <unistd.h>

#include <ppu-types.h>
#include <sys/process.h>
#include <sys/systime.h>
#include <sysutil/sysutil.h>
#include <io/pad.h>

#include "assets.h"
#include "rsxutil.h"

SYS_PROCESS_PARAM(1001, 0x100000);

static const int VIEW_W = 1280;
static const int VIEW_H = 720;
static const int MAX_ENEMIES = 100;
static const int MAX_BULLETS = 80;
static const int MAX_PICKUPS = 80;

enum ScreenState {
	SCREEN_MENU,
	SCREEN_OPTIONS,
	SCREEN_PLAY,
	SCREEN_LEVELUP,
	SCREEN_PAUSE,
	SCREEN_SHOP,
	SCREEN_END
};

struct Enemy {
	int active;
	int type;
	float x, y, hp, maxHp, speed, damage, goldValue, touchCooldown;
	int size;
};

struct Bullet {
	int active;
	float x, y, vx, vy, damage;
};

struct Pickup {
	int active;
	float x, y;
	int value;
};

struct SpawnGroup {
	int type, minCount, maxCount;
	float nextSpawnAt, interval, intervalReduction, minInterval;
};

static volatile int running = 1;
static Enemy enemies[MAX_ENEMIES];
static Bullet bullets[MAX_BULLETS];
static Pickup pickups[MAX_PICKUPS];
static ScreenState screen = SCREEN_MENU;
static int menuSelection = 0;
static int upgradeSelection = 0;
static int previousCross = 0;
static int previousCircle = 0;
static int previousStart = 0;
static int previousUp = 0;
static int previousDown = 0;
static int previousLeft = 0;
static int previousRight = 0;
static int shopSelection = 0;
static int shopBought[3];
static float playerX = 640.0f;
static float playerY = 400.0f;
static float playerHp = 10.0f;
static float playerMaxHp = 10.0f;
static float playerSpeed = 300.0f;
static float playerDamage = 12.0f;
static float playerDamageMultiplier = 1.0f;
static float playerAttackSpeed = 1.0f;
static float playerArmor = 0.0f;
static float playerInvincibility = 0.0f;
static float fireCooldown = 0.0f;
static float playerMoveTime = 0.0f;
static float playerIdleTime = 0.0f;
static int playerMoving = 0;
static int wasPlayerMoving = 0;
static float runTime = 20.0f;
static float waveElapsed = 0.0f;
static float currentXp = 0.0f;
static int level = 0;
static int waveNumber = 1;
static int waveGroupCount = 0;
static SpawnGroup waveGroups[4];
static int gold = 0;
static int killCount = 0;
static int won = 0;
static u32 frameCounter = 0;
static padData currentPad;
static padInfo currentPadInfo;

static const u32 FONT[36][7] = {
	{14,17,17,31,17,17,17}, {30,17,17,30,17,17,30}, {14,17,16,16,16,17,14},
	{30,17,17,17,17,17,30}, {31,16,16,30,16,16,31}, {31,16,16,30,16,16,16},
	{14,17,16,23,17,17,15}, {17,17,17,31,17,17,17}, {14,4,4,4,4,4,14},
	{7,2,2,2,18,18,12}, {17,18,20,24,20,18,17}, {16,16,16,16,16,16,31},
	{17,27,21,21,17,17,17}, {17,25,21,19,17,17,17}, {14,17,17,17,17,17,14},
	{30,17,17,30,16,16,16}, {14,17,17,17,21,18,13}, {30,17,17,30,20,18,17},
	{15,16,16,14,1,1,30}, {31,4,4,4,4,4,4}, {17,17,17,17,17,17,14},
	{17,17,17,17,17,10,4}, {17,17,17,21,21,21,10}, {17,17,10,4,10,17,17},
	{17,17,10,4,4,4,4}, {31,1,2,4,8,16,31},
	{14,17,19,21,25,17,14}, {4,12,4,4,4,4,14}, {14,17,1,2,4,8,31},
	{30,1,1,14,1,1,30}, {2,6,10,18,31,2,2}, {31,16,16,30,1,1,30},
	{14,16,16,30,17,17,14}, {31,1,2,4,8,8,8}, {14,17,17,14,17,17,14},
	{14,17,17,15,1,1,14},
};

static inline int minInt(int a, int b) { return a < b ? a : b; }
static inline int maxInt(int a, int b) { return a > b ? a : b; }

static void drawRect(int x, int y, int w, int h, u32 color)
{
	if (w <= 0 || h <= 0) return;
	int x0 = (x * (int)display_width) / VIEW_W;
	int y0 = (y * (int)display_height) / VIEW_H;
	int x1 = ((x + w) * (int)display_width) / VIEW_W;
	int y1 = ((y + h) * (int)display_height) / VIEW_H;
	x0 = maxInt(0, x0); y0 = maxInt(0, y0);
	x1 = minInt((int)display_width, x1); y1 = minInt((int)display_height, y1);
	for (int yy = y0; yy < y1; ++yy) {
		u32 *row = color_buffer[curr_fb] + yy * (color_pitch / 4) + x0;
		for (int xx = x0; xx < x1; ++xx) *row++ = color;
	}
}

static void clearScreen(u32 color)
{
	u32 count = display_height * (color_pitch / 4);
	u32 *pixels = color_buffer[curr_fb];
	for (u32 i = 0; i < count; ++i) pixels[i] = color;
}

static void drawEllipse(int cx, int cy, int rx, int ry, u32 color)
{
	if (rx < 1 || ry < 1) return;
	for (int dy = -ry; dy <= ry; ++dy) {
		float t = (float)(dy * dy) / (float)(ry * ry);
		int span = (int)(rx * sqrtf(1.0f - t));
		drawRect(cx - span, cy + dy, span * 2 + 1, 1, color);
	}
}

static void drawCircle(int cx, int cy, int radius, u32 color)
{
	drawEllipse(cx, cy, radius, radius, color);
}

static void drawTexture(const TextureAsset &texture, int x, int y, int w, int h, int flipX)
{
	if (!texture.argb || !texture.width || !texture.height || w <= 0 || h <= 0) return;
	int x0 = (x * (int)display_width) / VIEW_W;
	int y0 = (y * (int)display_height) / VIEW_H;
	int x1 = ((x + w) * (int)display_width) / VIEW_W;
	int y1 = ((y + h) * (int)display_height) / VIEW_H;
	int screenW = x1 - x0;
	int screenH = y1 - y0;
	int left = maxInt(0, x0), top = maxInt(0, y0);
	int right = minInt((int)display_width, x1), bottom = minInt((int)display_height, y1);
	if (screenW <= 0 || screenH <= 0) return;
	for (int sy = top; sy < bottom; ++sy) {
		int srcY = ((sy - y0) * (int)texture.height) / screenH;
		if (srcY >= (int)texture.height) srcY = texture.height - 1;
		const u32 *sourceRow = texture.argb + srcY * (texture.pitch / 4);
		u32 *dest = color_buffer[curr_fb] + sy * (color_pitch / 4) + left;
		for (int sx = left; sx < right; ++sx, ++dest) {
			int srcX = ((sx - x0) * (int)texture.width) / screenW;
			if (srcX >= (int)texture.width) srcX = texture.width - 1;
			if (flipX) srcX = (int)texture.width - 1 - srcX;
			u32 source = sourceRow[srcX];
			unsigned int a = (source >> 24) & 0xFF;
			if (a == 0) continue;
			unsigned int r = (source >> 16) & 0xFF;
			unsigned int g = (source >> 8) & 0xFF;
			unsigned int b = source & 0xFF;
			if (a == 255) {
				*dest = 0xFF000000 | (r << 16) | (g << 8) | b;
			} else {
				unsigned int old = *dest;
				unsigned int dr = (old >> 16) & 0xFF;
				unsigned int dg = (old >> 8) & 0xFF;
				unsigned int db = old & 0xFF;
				r = (r * a + dr * (255 - a) + 127) / 255;
				g = (g * a + dg * (255 - a) + 127) / 255;
				b = (b * a + db * (255 - a) + 127) / 255;
				*dest = 0xFF000000 | (r << 16) | (g << 8) | b;
			}
		}
	}
}

static void drawTextureRegion(const TextureAsset &texture, int sourceX, int sourceY, int sourceW, int sourceH,
	int x, int y, int w, int h, int flipX)
{
	if (!texture.argb || !texture.width || !texture.height || w <= 0 || h <= 0 || sourceW <= 0 || sourceH <= 0) return;
	if (sourceX < 0 || sourceY < 0 || sourceX + sourceW > (int)texture.width || sourceY + sourceH > (int)texture.height) return;
	int x0 = (x * (int)display_width) / VIEW_W;
	int y0 = (y * (int)display_height) / VIEW_H;
	int x1 = ((x + w) * (int)display_width) / VIEW_W;
	int y1 = ((y + h) * (int)display_height) / VIEW_H;
	int screenW = x1 - x0;
	int screenH = y1 - y0;
	int left = maxInt(0, x0), top = maxInt(0, y0);
	int right = minInt((int)display_width, x1), bottom = minInt((int)display_height, y1);
	if (screenW <= 0 || screenH <= 0) return;
	for (int sy = top; sy < bottom; ++sy) {
		int srcY = sourceY + ((sy - y0) * sourceH) / screenH;
		if (srcY >= sourceY + sourceH) srcY = sourceY + sourceH - 1;
		const u32 *sourceRow = texture.argb + srcY * (texture.pitch / 4);
		u32 *dest = color_buffer[curr_fb] + sy * (color_pitch / 4) + left;
		for (int sx = left; sx < right; ++sx, ++dest) {
			int localX = ((sx - x0) * sourceW) / screenW;
			if (localX >= sourceW) localX = sourceW - 1;
			int srcX = sourceX + (flipX ? sourceW - 1 - localX : localX);
			u32 source = sourceRow[srcX];
			unsigned int a = (source >> 24) & 0xFF;
			if (a == 0) continue;
			unsigned int r = (source >> 16) & 0xFF;
			unsigned int g = (source >> 8) & 0xFF;
			unsigned int b = source & 0xFF;
			if (a == 255) {
				*dest = 0xFF000000 | (r << 16) | (g << 8) | b;
			} else {
				unsigned int old = *dest;
				unsigned int dr = (old >> 16) & 0xFF;
				unsigned int dg = (old >> 8) & 0xFF;
				unsigned int db = old & 0xFF;
				r = (r * a + dr * (255 - a) + 127) / 255;
				g = (g * a + dg * (255 - a) + 127) / 255;
				b = (b * a + db * (255 - a) + 127) / 255;
				*dest = 0xFF000000 | (r << 16) | (g << 8) | b;
			}
		}
	}
}

static void drawGlyph(int x, int y, char c, int scale, u32 color)
{
	int index = -1;
	if (c >= 'A' && c <= 'Z') index = c - 'A';
	else if (c >= '0' && c <= '9') index = 26 + c - '0';
	if (index >= 0) {
		for (int row = 0; row < 7; ++row)
			for (int col = 0; col < 5; ++col)
				if (FONT[index][row] & (1 << (4 - col)))
					drawRect(x + col * scale, y + row * scale, scale, scale, color);
		return;
	}
	if (c == ':') { drawRect(x + scale, y + 2*scale, scale, scale, color); drawRect(x + scale, y + 5*scale, scale, scale, color); }
	else if (c == '.') drawRect(x + 2*scale, y + 6*scale, scale, scale, color);
	else if (c == '!') { drawRect(x + 2*scale, y, scale, 5*scale, color); drawRect(x + 2*scale, y + 6*scale, scale, scale, color); }
	else if (c == '?') { drawRect(x + scale, y, 3*scale, scale, color); drawRect(x + 3*scale, y + scale, 2*scale, scale, color); drawRect(x + 3*scale, y + 2*scale, scale, 2*scale, color); drawRect(x + 2*scale, y + 5*scale, scale, scale, color); }
	else if (c == '+') { drawRect(x + 2*scale, y + scale, scale, 5*scale, color); drawRect(x, y + 3*scale, 5*scale, scale, color); }
	else if (c == '-') drawRect(x, y + 3*scale, 5*scale, scale, color);
	else if (c == '/') { for (int i = 0; i < 7; ++i) drawRect(x + (4 - i/2)*scale, y + i*scale, scale, scale, color); }
}

static void drawText(int x, int y, const char *text, int scale, u32 color)
{
	for (int i = 0; text[i]; ++i) {
		char c = text[i];
		if (c >= 'a' && c <= 'z') c = (char)(c - 'a' + 'A');
		drawGlyph(x, y, c, scale, color);
		x += 6 * scale;
	}
}

static int textWidth(const char *text, int scale)
{
	return text && text[0] ? ((int)strlen(text) * 6 - 1) * scale : 0;
}

static float sampleLoop(float time, float duration, const float *values, int count)
{
	if (!values || count < 2 || duration <= 0.0f) return values ? values[0] : 0.0f;
	float t = fmodf(time, duration);
	if (t < 0.0f) t += duration;
	float step = duration / (float)(count - 1);
	int index = (int)(t / step);
	if (index >= count - 1) index = count - 2;
	float fraction = (t - (float)index * step) / step;
	return values[index] + (values[index + 1] - values[index]) * fraction;
}

static void drawCentered(int y, const char *text, int scale, u32 color)
{
	drawText((VIEW_W - textWidth(text, scale)) / 2, y, text, scale, color);
}

static void drawBar(int x, int y, int w, int h, float fraction, u32 fill, u32 back)
{
	if (fraction < 0.0f) fraction = 0.0f;
	if (fraction > 1.0f) fraction = 1.0f;
	drawRect(x, y, w, h, 0xFF03070C);
	drawRect(x + 2, y + 2, w - 4, h - 4, back);
	drawRect(x + 2, y + 2, (int)((w - 4) * fraction), h - 4, fill);
}

static void drawPlayer(int x, int y)
{
	static const float moveY[] = {-24.0f, -14.0f, -29.0f, -24.0f, -14.0f, -29.0f, -24.0f};
	static const float moveScaleX[] = {1.0f, 1.2f, 0.9f, 1.0f, 1.2f, 0.9f, 1.0f};
	static const float moveScaleY[] = {1.0f, 0.8f, 1.1f, 1.0f, 0.8f, 1.1f, 1.0f};
	static const float rightX[] = {-16.0f, -11.4325f, 12.6265f, 13.0f, 14.98f, -7.66991f, -16.0f};
	static const float rightY[] = {18.0f, 20.0598f, 20.136f, 20.0f, 17.9527f, 20.822f, 18.0f};
	static const float leftX[] = {15.0f, 11.5003f, -16.8894f, -15.0f, -12.0619f, -0.132312f, 15.0f};
	static const float leftY[] = {18.0f, 16.286f, 18.0515f, 19.0f, 19.9366f, 20.8938f, 18.0f};
	static const float idleY[] = {-24.0f, -19.0f, -24.0f};
	static const float idleScaleX[] = {1.0f, 1.15f, 1.0f};
	static const float idleScaleY[] = {1.0f, 0.85f, 1.0f};
	const float viewScale = 2.0f / 3.0f;
	float animY, scaleX, scaleY, legRightX, legRightY, legLeftX, legLeftY;
	if (playerMoving) {
		animY = sampleLoop(playerMoveTime, 0.6f, moveY, 7);
		scaleX = sampleLoop(playerMoveTime, 0.6f, moveScaleX, 7);
		scaleY = sampleLoop(playerMoveTime, 0.6f, moveScaleY, 7);
		legRightX = sampleLoop(playerMoveTime, 0.6f, rightX, 7);
		legRightY = sampleLoop(playerMoveTime, 0.6f, rightY, 7);
		legLeftX = sampleLoop(playerMoveTime, 0.6f, leftX, 7);
		legLeftY = sampleLoop(playerMoveTime, 0.6f, leftY, 7);
	} else {
		animY = sampleLoop(playerIdleTime, 1.0f, idleY, 3);
		scaleX = sampleLoop(playerIdleTime, 1.0f, idleScaleX, 3);
		scaleY = sampleLoop(playerIdleTime, 1.0f, idleScaleY, 3);
		legRightX = -16.0f; legRightY = 18.0f;
		legLeftX = 15.0f; legLeftY = 18.0f;
	}
	float centerY = (float)y + animY * viewScale;
	int bodyW = (int)(150.0f * viewScale * scaleX);
	int bodyH = (int)(150.0f * viewScale * scaleY);
	int legW = (int)(50.0f * viewScale * scaleX);
	int legH = (int)(50.0f * viewScale * scaleY);
	drawEllipse(x, y + 28, 31, 10, 0xFF080C13);
	if (gameAssets.playerLegs.argb) {
		int rightCx = x + (int)((legRightX - 3.0f) * viewScale * scaleX);
		int rightCy = y + (int)((animY + legRightY + 7.0f) * viewScale * scaleY);
		int leftCx = x + (int)((legLeftX + 4.0f) * viewScale * scaleX);
		int leftCy = y + (int)((animY + legLeftY + 7.0f) * viewScale * scaleY);
		drawTextureRegion(gameAssets.playerLegs, 0, 0, 50, 50, rightCx - legW/2, rightCy - legH/2, legW, legH, 0);
		drawTextureRegion(gameAssets.playerLegs, 50, 0, 50, 50, leftCx - legW/2, leftCy - legH/2, legW, legH, 0);
	} else {
		drawRect(x - 18, y + 12, 10, 22, 0xFF7B532D);
		drawRect(x + 8, y + 12, 10, 22, 0xFF7B532D);
	}
	if (gameAssets.playerBody.argb)
		drawTexture(gameAssets.playerBody, x - bodyW/2, (int)centerY - bodyH/2, bodyW, bodyH, 0);
	else {
		drawEllipse(x, (int)centerY, 30, 36, 0xFF673D28);
		drawEllipse(x, (int)centerY - 1, 26, 31, 0xFFF0B04B);
	}
	drawEllipse(x - (int)(12.0f * scaleX), (int)centerY - (int)(6.0f * scaleY), 3, 5, 0xFF181414);
	drawEllipse(x + (int)(12.0f * scaleX), (int)centerY - (int)(6.0f * scaleY), 3, 5, 0xFF181414);
	drawRect(x - 6, (int)centerY + 10, 12, 3, 0xFF9C452B);
	int flipPistol = 0;
	float nearest = 999999.0f;
	for (int i = 0; i < MAX_ENEMIES; ++i) {
		if (!enemies[i].active) continue;
		float dx = enemies[i].x - x, dy = enemies[i].y - y;
		float distance = dx * dx + dy * dy;
		if (distance < nearest) { nearest = distance; flipPistol = dx < 0.0f; }
	}
	if (gameAssets.pistol.argb)
		drawTexture(gameAssets.pistol, x + (flipPistol ? -38 : 12), (int)centerY - 16, 38, 38, flipPistol);
	else {
		drawRect(x + 18, (int)centerY + 2, 15, 8, 0xFF242C37);
		drawRect(x + 29, (int)centerY + 4, 8, 4, 0xFFFFD06D);
	}
}

static void drawEnemy(const Enemy &e)
{
	int r = e.size;
	drawEllipse((int)e.x, (int)e.y + r, r + 3, 5, 0xFF070A0F);
	const TextureAsset *sprite = &gameAssets.babyAlien;
	if (e.type == 1 && gameAssets.chaser.argb) sprite = &gameAssets.chaser;
	else if (e.type == 2 && gameAssets.bruiser.argb) sprite = &gameAssets.bruiser;
	if (sprite->argb) {
		int spriteSize = e.type == 2 ? 58 : 48;
		drawTexture(*sprite, (int)e.x - spriteSize/2, (int)e.y - spriteSize/2, spriteSize, spriteSize, 0);
	} else {
		drawCircle((int)e.x, (int)e.y, r + 2, 0xFF351C27);
		drawCircle((int)e.x, (int)e.y - 1, r, 0xFFD75555);
		drawEllipse((int)e.x - r/3, (int)e.y - 2, 2, 3, 0xFF1E1317);
		drawEllipse((int)e.x + r/3, (int)e.y - 2, 2, 3, 0xFF1E1317);
	}
	drawBar((int)e.x - r, (int)e.y - r - 10, r * 2, 5, e.hp / e.maxHp, 0xFFED5B57, 0xFF45272D);
}

static int nextLevelXp(void)
{
	int levelIndex = level + 4;
	return levelIndex * levelIndex;
}

static float waveDurationFor(int wave)
{
	static const int durations[20] = {20,25,30,35,40,45,50,55,60,60,60,60,60,60,60,60,60,60,60,90};
	if (wave < 1) wave = 1;
	if (wave > 20) return 90.0f;
	return (float)durations[wave - 1];
}

static void addWaveGroup(int type, int minCount, int maxCount, float firstSpawn,
	float interval, float intervalReduction, float minInterval)
{
	if (waveGroupCount >= 4) return;
	SpawnGroup &group = waveGroups[waveGroupCount++];
	group.type = type;
	group.minCount = minCount;
	group.maxCount = maxCount;
	group.nextSpawnAt = firstSpawn;
	group.interval = interval;
	group.intervalReduction = intervalReduction;
	group.minInterval = minInterval;
}

static void startWave(int wave)
{
	waveNumber = wave;
	runTime = waveDurationFor(wave);
	waveElapsed = 0.0f;
	memset(enemies, 0, sizeof(enemies));
	memset(bullets, 0, sizeof(bullets));
	memset(pickups, 0, sizeof(pickups));
	memset(waveGroups, 0, sizeof(waveGroups));
	waveGroupCount = 0;
	if (wave == 1) {
		addWaveGroup(0, 4, 5, 1.0f, 3.0f, 0.0f, 1.0f);
	} else if (wave == 2) {
		addWaveGroup(1, 3, 4, 1.0f, 3.0f, 0.0f, 1.0f);
		addWaveGroup(0, 4, 5, 10.0f, 5.0f, 0.0f, 1.0f);
	} else if (wave == 3) {
		addWaveGroup(0, 5, 6, 1.0f, 3.0f, 0.0f, 1.0f);
		addWaveGroup(1, 3, 4, 10.0f, 7.0f, 1.0f, 3.0f);
	}
	playerX = 640.0f;
	playerY = 405.0f;
	fireCooldown = 0.25f;
	playerInvincibility = 0.0f;
	screen = SCREEN_PLAY;
}

static void endWave(void)
{
	for (int i = 0; i < MAX_PICKUPS; ++i) {
		if (pickups[i].active) gold += pickups[i].value;
	}
	memset(enemies, 0, sizeof(enemies));
	memset(bullets, 0, sizeof(bullets));
	memset(pickups, 0, sizeof(pickups));
	if (waveNumber >= 3) {
		won = 1;
		screen = SCREEN_END;
	} else {
		shopSelection = 0;
		memset(shopBought, 0, sizeof(shopBought));
		screen = SCREEN_SHOP;
	}
}

static void resetRun(void)
{
	playerHp = playerMaxHp = 10.0f;
	playerSpeed = 300.0f; playerDamage = 12.0f;
	playerDamageMultiplier = 1.0f; playerAttackSpeed = 1.0f; playerArmor = 0.0f;
	playerMoveTime = playerIdleTime = 0.0f;
	playerMoving = wasPlayerMoving = 0;
	currentXp = 0.0f; gold = 0; level = 0; killCount = 0; won = 0;
	upgradeSelection = 0;
	startWave(1);
}

static void spawnEnemy(int type)
{
	for (int i = 0; i < MAX_ENEMIES; ++i) {
		if (enemies[i].active) continue;
		Enemy &e = enemies[i];
		e.active = 1;
		e.type = type;
		if (type == 1) {
			e.hp = e.maxHp = 1.0f;
			e.speed = 380.0f * (2.0f / 3.0f);
			e.damage = 1.0f; e.goldValue = 1.0f;
		} else if (type == 2) {
			e.hp = e.maxHp = 20.0f;
			e.speed = 300.0f * (2.0f / 3.0f);
			e.damage = 2.0f; e.goldValue = 3.0f;
		} else {
			e.hp = e.maxHp = 3.0f;
			e.speed = (250.0f + (float)(rand() % 101 - 50)) * (2.0f / 3.0f);
			e.damage = 1.0f; e.goldValue = 1.0f;
		}
		e.touchCooldown = 0.0f;
		e.size = 13 + (rand() % 5);
		int side = rand() % 4;
		if (side == 0) { e.x = 24.0f; e.y = 110.0f + (float)(rand() % 580); }
		else if (side == 1) { e.x = 1256.0f; e.y = 110.0f + (float)(rand() % 580); }
		else if (side == 2) { e.x = 60.0f + (float)(rand() % 1160); e.y = 105.0f; }
		else { e.x = 60.0f + (float)(rand() % 1160); e.y = 690.0f; }
		return;
	}
}

static void fireAtNearest(void)
{
	int target = -1;
	float best = 267.0f * 267.0f;
	for (int i = 0; i < MAX_ENEMIES; ++i) {
		if (!enemies[i].active) continue;
		float dx = enemies[i].x - playerX;
		float dy = enemies[i].y - playerY;
		float d2 = dx*dx + dy*dy;
		if (d2 < best) { best = d2; target = i; }
	}
	if (target < 0) return;
	for (int i = 0; i < MAX_BULLETS; ++i) {
		if (bullets[i].active) continue;
		float dx = enemies[target].x - playerX;
		float dy = enemies[target].y - playerY;
		float length = sqrtf(dx*dx + dy*dy);
		if (length < 1.0f) length = 1.0f;
		bullets[i].active = 1;
		bullets[i].x = playerX + dx / length * 32.0f;
		bullets[i].y = playerY + dy / length * 32.0f;
		bullets[i].vx = dx / length * 2000.0f;
		bullets[i].vy = dy / length * 2000.0f;
		bullets[i].damage = playerDamage * playerDamageMultiplier;
		break;
	}
}

static void updateGame(float dt)
{
	if (screen != SCREEN_PLAY) return;
	runTime -= dt;
	if (runTime <= 0.0f) { runTime = 0.0f; endWave(); return; }
	waveElapsed += dt;
	if (playerInvincibility > 0.0f) playerInvincibility -= dt;

	float mx = ((int)currentPad.ANA_L_H - 128) / 127.0f;
	float my = ((int)currentPad.ANA_L_V - 128) / 127.0f;
	if (fabsf(mx) < 0.18f) mx = 0.0f;
	if (fabsf(my) < 0.18f) my = 0.0f;
	if (currentPad.BTN_LEFT) mx = -1.0f;
	if (currentPad.BTN_RIGHT) mx = 1.0f;
	if (currentPad.BTN_UP) my = -1.0f;
	if (currentPad.BTN_DOWN) my = 1.0f;
	float mlen = sqrtf(mx*mx + my*my);
	if (mlen > 1.0f) { mx /= mlen; my /= mlen; }
	playerMoving = mlen > 0.12f;
	if (playerMoving && !wasPlayerMoving) playerMoveTime = 0.0f;
	if (!playerMoving && wasPlayerMoving) playerIdleTime = 0.0f;
	if (playerMoving) playerMoveTime += dt;
	else playerIdleTime += dt;
	wasPlayerMoving = playerMoving;
	playerX += mx * playerSpeed * dt;
	playerY += my * playerSpeed * dt;
	if (playerX < 45.0f) playerX = 45.0f;
	if (playerX > 1235.0f) playerX = 1235.0f;
	if (playerY < 112.0f) playerY = 112.0f;
	if (playerY > 672.0f) playerY = 672.0f;

	for (int groupIndex = 0; groupIndex < waveGroupCount; ++groupIndex) {
		SpawnGroup &group = waveGroups[groupIndex];
		if (waveElapsed >= group.nextSpawnAt && group.nextSpawnAt <= waveDurationFor(waveNumber)) {
			int count = group.minCount + rand() % (group.maxCount - group.minCount + 1);
			for (int i = 0; i < count; ++i) spawnEnemy(group.type);
			group.nextSpawnAt += group.interval;
			group.interval -= group.intervalReduction;
			if (group.interval < group.minInterval) group.interval = group.minInterval;
		}
	}
	fireCooldown -= dt;
	if (fireCooldown <= 0.0f) { fireAtNearest(); fireCooldown = 1.0f / playerAttackSpeed; }

	for (int i = 0; i < MAX_ENEMIES; ++i) {
		Enemy &e = enemies[i];
		if (!e.active) continue;
		float dx = playerX - e.x, dy = playerY - e.y;
		float d = sqrtf(dx*dx + dy*dy);
		if (d > 0.1f) { e.x += dx / d * e.speed * dt; e.y += dy / d * e.speed * dt; }
		e.touchCooldown -= dt;
		if (d < 31.0f && playerInvincibility <= 0.0f) {
			playerHp -= e.damage / (1.0f + playerArmor * 0.25f);
			playerInvincibility = 0.3f;
			if (playerHp <= 0.0f) { playerHp = 0.0f; won = 0; screen = SCREEN_END; return; }
		}
	}

	for (int i = 0; i < MAX_BULLETS; ++i) {
		Bullet &b = bullets[i];
		if (!b.active) continue;
		float oldX = b.x, oldY = b.y;
		b.x += b.vx * dt; b.y += b.vy * dt;
		if (b.x < -10 || b.x > 1290 || b.y < 90 || b.y > 730) { b.active = 0; continue; }
		float segmentX = b.x - oldX, segmentY = b.y - oldY;
		float segmentLength2 = segmentX * segmentX + segmentY * segmentY;
		for (int j = 0; j < MAX_ENEMIES; ++j) {
			Enemy &e = enemies[j];
			if (!e.active) continue;
			float fromX = e.x - oldX, fromY = e.y - oldY;
			float along = segmentLength2 > 0.0f ? (fromX * segmentX + fromY * segmentY) / segmentLength2 : 0.0f;
			if (along < 0.0f) along = 0.0f;
			if (along > 1.0f) along = 1.0f;
			float dx = oldX + along * segmentX - e.x;
			float dy = oldY + along * segmentY - e.y;
			float hit = (float)(e.size + 6);
			if (dx*dx + dy*dy < hit*hit) {
				b.active = 0;
				e.hp -= b.damage;
				if (e.hp <= 0.0f) {
					e.active = 0; ++killCount;
					for (int k = 0; k < MAX_PICKUPS; ++k) {
						if (pickups[k].active) continue;
						pickups[k].active = 1; pickups[k].x = e.x; pickups[k].y = e.y;
						pickups[k].value = (int)e.goldValue; break;
					}
				}
				break;
			}
		}
	}

	for (int i = 0; i < MAX_PICKUPS; ++i) {
		Pickup &p = pickups[i];
		if (!p.active) continue;
		float dx = playerX - p.x, dy = playerY - p.y;
		float d = sqrtf(dx*dx + dy*dy);
		if (d < 175.0f && d > 0.1f) {
			p.x += dx / d * 180.0f * dt;
			p.y += dy / d * 180.0f * dt;
		}
		if (d < 26.0f) {
			p.active = 0;
			gold += p.value;
			currentXp += (float)p.value;
			if (currentXp >= (float)nextLevelXp()) {
				currentXp -= (float)nextLevelXp();
				++level;
				playerMaxHp += 1.0f;
				upgradeSelection = 0;
				screen = SCREEN_LEVELUP;
				return;
			}
		}
	}
}

static void applyUpgrade(void)
{
	if (upgradeSelection == 0) playerDamage += 1.0f;
	else if (upgradeSelection == 1) playerSpeed += 15.0f;
	else { playerMaxHp += 3.0f; playerHp += 3.0f; if (playerHp > playerMaxHp) playerHp = playerMaxHp; }
	screen = SCREEN_PLAY;
}

static void buyShopItem(int itemIndex)
{
	static const int prices[3] = {20, 15, 15};
	if (itemIndex < 0 || itemIndex >= 3 || shopBought[itemIndex] || gold < prices[itemIndex]) return;
	gold -= prices[itemIndex];
	shopBought[itemIndex] = 1;
	if (itemIndex == 0) {
		playerAttackSpeed *= 1.10f;
		playerDamageMultiplier *= 0.98f;
	} else if (itemIndex == 1) {
		playerArmor += 1.0f;
		playerSpeed -= 1.333f;
	} else {
		playerMaxHp += 3.0f;
		playerDamageMultiplier *= 0.99f;
	}
}

static void continueFromShop(void)
{
	if (waveNumber < 3) startWave(waveNumber + 1);
}

static void inputFrame(void)
{
	int cross = currentPad.BTN_CROSS && !previousCross;
	int circle = currentPad.BTN_CIRCLE && !previousCircle;
	int start = currentPad.BTN_START && !previousStart;
	int up = currentPad.BTN_UP && !previousUp;
	int down = currentPad.BTN_DOWN && !previousDown;
	int left = currentPad.BTN_LEFT && !previousLeft;
	int right = currentPad.BTN_RIGHT && !previousRight;
	previousCross = currentPad.BTN_CROSS ? 1 : 0;
	previousCircle = currentPad.BTN_CIRCLE ? 1 : 0;
	previousStart = currentPad.BTN_START ? 1 : 0;
	previousUp = currentPad.BTN_UP ? 1 : 0;
	previousDown = currentPad.BTN_DOWN ? 1 : 0;
	previousLeft = currentPad.BTN_LEFT ? 1 : 0;
	previousRight = currentPad.BTN_RIGHT ? 1 : 0;

	if (screen == SCREEN_MENU) {
		if (up && menuSelection > 0) --menuSelection;
		if (down && menuSelection < 2) ++menuSelection;
		if (cross) {
			if (menuSelection == 0) resetRun();
			else if (menuSelection == 1) screen = SCREEN_OPTIONS;
			else running = 0;
		}
	}
	else if (screen == SCREEN_OPTIONS) {
		if (circle || cross) screen = SCREEN_MENU;
	}
	else if (screen == SCREEN_PLAY) {
		if (start) screen = SCREEN_PAUSE;
	}
	else if (screen == SCREEN_PAUSE) {
		if (cross || start) screen = SCREEN_PLAY;
		else if (circle) screen = SCREEN_MENU;
	}
	else if (screen == SCREEN_LEVELUP) {
		if (up && upgradeSelection > 0) --upgradeSelection;
		if (down && upgradeSelection < 2) ++upgradeSelection;
		if (cross) applyUpgrade();
	}
	else if (screen == SCREEN_SHOP) {
		if (left && shopSelection > 0 && shopSelection < 3) --shopSelection;
		if (right && shopSelection < 2) ++shopSelection;
		if (down && shopSelection < 3) shopSelection = 3;
		if (up && shopSelection == 3) shopSelection = 2;
		if (cross) {
			if (shopSelection < 3) buyShopItem(shopSelection);
			else continueFromShop();
		}
		if (circle) continueFromShop();
	}
	else if (screen == SCREEN_END) {
		if (cross) resetRun();
		else if (circle) screen = SCREEN_MENU;
	}
}

static void drawBackground(void)
{
	clearScreen(0xFF101723);
	for (int x = 20; x < VIEW_W; x += 40) drawRect(x, 100, 1, 620, 0xFF182331);
	for (int y = 100; y < VIEW_H; y += 40) drawRect(0, y, VIEW_W, 1, 0xFF182331);
	drawRect(0, 0, VIEW_W, 92, 0xFF0A1019);
	for (int y = 92; y < 99; ++y) drawRect(0, y, VIEW_W, 1, (y & 1) ? 0xFF283442 : 0xFF1B2734);
}

static void drawTitleBackground(void)
{
	if (gameAssets.titleBackground.argb)
		drawTexture(gameAssets.titleBackground, 0, 0, VIEW_W, VIEW_H, 0);
	else
		drawBackground();
}

static void drawMenu(void)
{
	drawTitleBackground();
	if (gameAssets.titleLogo.argb)
		drawTexture(gameAssets.titleLogo, 355, 54, 570, 168, 0);
	else
		drawCentered(95, "BRO TATO", 8, 0xFFF2B851);
	drawText(74, 385, "PS3 BASE GAME SLICE", 2, 0xFFE2E6EB);
	const char *labels[3] = {"START RUN", "OPTIONS", "EXIT"};
	for (int i = 0; i < 3; ++i) {
		int y = 420 + i * 60;
		u32 border = (i == menuSelection) ? 0xFFF2B851 : 0xFF3D4A58;
		u32 fill = (i == menuSelection) ? 0xFF35313A : 0xFF1B2531;
		drawRect(64, y, 310, 48, border);
		drawRect(68, y + 4, 302, 40, fill);
		drawText(91, y + 15, labels[i], 3, 0xFFF1F3F6);
	}
	if (gameAssets.crossButton.argb) drawTexture(gameAssets.crossButton, 70, 615, 28, 28, 0);
	drawText(106, 624, "SELECT   D-PAD MOVE", 2, 0xFFE2E6EB);
}

static void drawOptions(void)
{
	drawTitleBackground();
	drawRect(304, 192, 672, 358, 0xE20A111B);
	drawCentered(150, "OPTIONS", 6, 0xFFF2B851);
	drawCentered(260, "VIDEO MODE 1280 X 720", 3, 0xFFF1F3F6);
	drawCentered(320, "MOVE WITH LEFT STICK OR D-PAD", 3, 0xFFB9C6D4);
	drawCentered(370, "WEAPONS FIRE AUTOMATICALLY", 3, 0xFFB9C6D4);
	drawCentered(430, "START PAUSES THE RUN", 3, 0xFFB9C6D4);
	if (gameAssets.circleButton.argb) drawTexture(gameAssets.circleButton, 557, 586, 30, 30, 0);
	drawText(596, 596, "TO RETURN", 2, 0xFFF2B851);
}

static void drawGame(void)
{
	drawBackground();
	char timerText[16];
	int seconds = (int)runTime;
	int minutes = seconds / 60;
	seconds %= 60;
	sprintf(timerText, "%d:%02d", minutes, seconds);
	drawText(24, 19, "HP", 3, 0xFFF1F3F6);
	drawBar(70, 17, 220, 25, playerHp / playerMaxHp, 0xFFE35953, 0xFF4B2730);
	drawText(310, 20, "LVL", 2, 0xFFB9C6D4);
	char levelText[12]; sprintf(levelText, "%d", level + 1);
	drawText(350, 20, levelText, 2, 0xFFF2B851);
	drawText(398, 20, "XP", 2, 0xFFB9C6D4);
	drawBar(430, 18, 230, 23, currentXp / (float)nextLevelXp(), 0xFF68C9D4, 0xFF1F3D4A);
	if (gameAssets.materialHud.argb) drawTexture(gameAssets.materialHud, 675, 11, 30, 30, 0);
	drawText(712, 20, "GOLD", 2, 0xFFB9C6D4);
	char goldText[12]; sprintf(goldText, "%d", gold);
	drawText(765, 20, goldText, 2, 0xFFF2B851);
	drawText(960, 19, timerText, 3, 0xFFF1F3F6);
	drawText(1060, 23, "W", 2, 0xFFB9C6D4);
	char waveText[12]; sprintf(waveText, "%d", waveNumber);
	drawText(1082, 23, waveText, 2, 0xFFF2B851);
	drawText(1140, 23, "K", 2, 0xFFB9C6D4);
	char killsText[12]; sprintf(killsText, "%d", killCount);
	drawText(1160, 23, killsText, 2, 0xFFF2B851);

	for (int i = 0; i < MAX_PICKUPS; ++i)
		if (pickups[i].active) {
			int frame = (frameCounter / 8 + i) % 11;
			if (gameAssets.materials[frame].argb)
				drawTexture(gameAssets.materials[frame], (int)pickups[i].x - 12, (int)pickups[i].y - 12, 24, 24, 0);
			else {
				drawRect((int)pickups[i].x - 6, (int)pickups[i].y - 6, 12, 12, 0xFF795A28);
				drawRect((int)pickups[i].x - 4, (int)pickups[i].y - 4, 8, 8, 0xFFFFD967);
			}
		}
	for (int i = 0; i < MAX_BULLETS; ++i)
		if (bullets[i].active) {
			int frame = (frameCounter / 4) & 1;
			if (gameAssets.bullets[frame].argb)
				drawTexture(gameAssets.bullets[frame], (int)bullets[i].x - 9, (int)bullets[i].y - 9, 18, 18, 0);
			else drawCircle((int)bullets[i].x, (int)bullets[i].y, 5, 0xFFFFDE8B);
		}
	for (int i = 0; i < MAX_ENEMIES; ++i)
		if (enemies[i].active) drawEnemy(enemies[i]);
	drawPlayer((int)playerX, (int)playerY);
	drawText(24, 690, "LEFT STICK MOVE   AUTO FIRE   START PAUSE", 2, 0xFFBBC7D2);

	if (screen == SCREEN_PAUSE) {
		drawRect(350, 240, 580, 210, 0xEE080D16);
		drawCentered(278, "PAUSED", 6, 0xFFF2B851);
		if (gameAssets.crossButton.argb) drawTexture(gameAssets.crossButton, 458, 376, 28, 28, 0);
		drawText(494, 385, "OR START TO RESUME", 2, 0xFFF1F3F6);
		if (gameAssets.circleButton.argb) drawTexture(gameAssets.circleButton, 520, 409, 28, 28, 0);
		drawText(556, 418, "TO MENU", 2, 0xFFB9C6D4);
	}
	else if (screen == SCREEN_LEVELUP) {
		drawRect(355, 202, 570, 340, 0xF00A111B);
		drawCentered(223, "LEVEL UP", 5, 0xFFF2B851);
		const char *items[3] = {"+1 DAMAGE", "+15 MOVE SPEED", "+3 MAX HP"};
		for (int i = 0; i < 3; ++i) {
			int y = 312 + i * 62;
			drawRect(430, y, 420, 46, i == upgradeSelection ? 0xFFF2B851 : 0xFF354250);
			drawRect(434, y + 4, 412, 38, i == upgradeSelection ? 0xFF36333A : 0xFF18232F);
			drawText((VIEW_W - textWidth(items[i], 3)) / 2, y + 15, items[i], 3, 0xFFF1F3F6);
		}
		if (gameAssets.crossButton.argb) drawTexture(gameAssets.crossButton, 496, 518, 26, 26, 0);
		drawText(530, 526, "CHOOSE   D-PAD SELECT", 2, 0xFFB9C6D4);
	}
}

static void drawShop(void)
{
	static const char *names[3] = {"COFFEE", "HELMET", "CAKE"};
	static const char *effect1[3] = {"+10% ATTACK SPEED", "+1 ARMOR", "+3 MAX HP"};
	static const char *effect2[3] = {"-2% DAMAGE", "-2 SPEED", "-1% DAMAGE"};
	static const int prices[3] = {20, 15, 15};
	if (gameAssets.shopBackground.argb)
		drawTexture(gameAssets.shopBackground, 0, 0, VIEW_W, VIEW_H, 0);
	else
		drawBackground();
	char title[40]; sprintf(title, "SHOP AFTER WAVE %d", waveNumber);
	drawCentered(30, title, 5, 0xFFF2B851);
	if (gameAssets.materialHud.argb) drawTexture(gameAssets.materialHud, 1050, 40, 34, 34, 0);
	drawText(1092, 48, "GOLD", 2, 0xFFE2E6EB);
	char goldText[16]; sprintf(goldText, "%d", gold);
	drawText(1148, 48, goldText, 2, 0xFFF2B851);
	for (int i = 0; i < 3; ++i) {
		int x = 70 + i * 380;
		int y = 166;
		drawRect(x, y, 350, 360, i == shopSelection ? 0xFFF2B851 : 0xFF636B73);
		drawRect(x + 5, y + 5, 340, 350, 0xF31A2027);
		if (gameAssets.shopItems[i].argb)
			drawTexture(gameAssets.shopItems[i], x + 132, y + 32, 86, 86, 0);
		drawText(x + (350 - textWidth(names[i], 3)) / 2, y + 139, names[i], 3, 0xFFF1F3F6);
		drawText(x + (350 - textWidth(effect1[i], 2)) / 2, y + 193, effect1[i], 2, 0xFFB9C6D4);
		drawText(x + (350 - textWidth(effect2[i], 2)) / 2, y + 223, effect2[i], 2, 0xFFB9C6D4);
		char priceText[28];
		if (shopBought[i]) sprintf(priceText, "PURCHASED");
		else sprintf(priceText, "COST %d GOLD", prices[i]);
		drawText(x + (350 - textWidth(priceText, 2)) / 2, y + 286, priceText,
			2, shopBought[i] ? 0xFF77D89B : 0xFFF2B851);
	}
	int buttonColor = shopSelection == 3 ? 0xFFF2B851 : 0xFF4B5661;
	drawRect(452, 564, 376, 60, buttonColor);
	drawRect(457, 569, 366, 50, shopSelection == 3 ? 0xFF35313A : 0xFF1B2531);
	char nextWaveText[32]; sprintf(nextWaveText, "START WAVE %d", waveNumber + 1);
	drawText((VIEW_W - textWidth(nextWaveText, 3)) / 2, 585, nextWaveText, 3, 0xFFF1F3F6);
	drawText(72, 659, "LEFT/RIGHT SELECT   CROSS BUY", 2, 0xFFE2E6EB);
	if (gameAssets.circleButton.argb) drawTexture(gameAssets.circleButton, 892, 651, 26, 26, 0);
	drawText(926, 659, "SKIP SHOP", 2, 0xFFE2E6EB);
}

static void drawEnd(void)
{
	drawBackground();
	drawCentered(190, won ? "THREE WAVES CLEAR" : "RUN OVER", won ? 5 : 7, won ? 0xFFF2B851 : 0xFFEF7770);
	char result[48]; sprintf(result, "KILLS %d   LEVEL %d", killCount, level + 1);
	drawCentered(330, result, 3, 0xFFF1F3F6);
	if (gameAssets.crossButton.argb) drawTexture(gameAssets.crossButton, 489, 419, 30, 30, 0);
	drawText(528, 429, "TO PLAY AGAIN", 2, 0xFFB9C6D4);
	if (gameAssets.circleButton.argb) drawTexture(gameAssets.circleButton, 520, 468, 30, 30, 0);
	drawText(559, 478, "TO MENU", 2, 0xFFB9C6D4);
}

static void onSysutilEvent(u64 status, u64 param, void *userdata)
{
	(void)param; (void)userdata;
	if (status == SYSUTIL_EXIT_GAME) running = 0;
}

int main(int argc, char **argv)
{
	(void)argc; (void)argv;
	void *host_addr = memalign(1024 * 1024, HOST_SIZE);
	if (!host_addr) return 1;
	init_screen(host_addr, HOST_SIZE);
	loadGameAssets();
	memset(&currentPad, 0, sizeof(currentPad));
	memset(&currentPadInfo, 0, sizeof(currentPadInfo));
	srand(1);
	ioPadInit(7);
	sysUtilRegisterCallback(SYSUTIL_EVENT_SLOT0, onSysutilEvent, NULL);

	s64 lastFrameTime = sysGetSystemTime();
	while (running) {
		s64 frameStart = sysGetSystemTime();
		float dt = (float)(frameStart - lastFrameTime) / 1000000.0f;
		lastFrameTime = frameStart;
		if (dt < 0.001f) dt = 0.001f;
		if (dt > 0.1f) dt = 0.1f;
		sysUtilCheckCallback();
		ioPadGetInfo(&currentPadInfo);
		memset(&currentPad, 0, sizeof(currentPad));
		if (currentPadInfo.status[0]) ioPadGetData(0, &currentPad);
		inputFrame();
		updateGame(dt);
		++frameCounter;
		if (screen == SCREEN_MENU) drawMenu();
		else if (screen == SCREEN_OPTIONS) drawOptions();
		else if (screen == SCREEN_SHOP) drawShop();
		else if (screen == SCREEN_PLAY || screen == SCREEN_LEVELUP || screen == SCREEN_PAUSE) drawGame();
		else drawEnd();
		flip();
		s64 frameEnd = sysGetSystemTime();
		s64 frameDuration = frameEnd - frameStart;
		if (frameDuration < 16667) sysUsleep((u32)(16667 - frameDuration));
	}
	unloadGameAssets();
	ioPadEnd();
	return 0;
}
