/*
 * Govee Prism output for WLED (ESP32, arduino-esp32 2.x / IDF 4.4).
 *
 * Govee Prism lamps use SM16825-class chips (16-bit R,G,B,W,5th) but expect an
 * 11-byte header before the pixel data, which stock WLED does not send.
 * WLED renders effects as usual; this usermod takes the last rendered frame,
 * applies brightness and gamma, and sends a full Prism frame on its own GPIO
 * using the legacy RMT driver on channel 4 (WLED buses use channels 0..3 here; keep to one or two LED outputs).
 *
 * WLED setup: one LED output of type SM16825 (RGB+WW+CW) on an UNUSED pin,
 * length = lamps x 3. That bus only exists so WLED renders pixels and shows
 * the white / CCT controls; the lamps are connected to this usermod's pin.
 *
 * Frame: C8 00 00 D8 g g g g g 00 20 + 216 slots x 5 x 16 bit, 800 kHz.
 */
#include "wled.h"
#include "driver/rmt.h"

#define PRISM_SLOTS      216
#define PRISM_HDR        11
#define PRISM_FRAME_LEN  (PRISM_HDR + PRISM_SLOTS * 10)

// RMT at 20 MHz (clk_div 4), 50 ns ticks — same timing as the stand-alone firmware
static const rmt_item32_t PRISM_BIT0 = {{{ 6, 1, 19, 0 }}};   // 300 ns high, 950 ns low
static const rmt_item32_t PRISM_BIT1 = {{{ 15, 1, 10, 0 }}};  // 750 ns high, 500 ns low

static void IRAM_ATTR prismTranslate(const void *src, rmt_item32_t *dest, size_t src_size,
                                     size_t wanted_num, size_t *translated_size, size_t *item_num) {
  if (src == nullptr || dest == nullptr) { *translated_size = 0; *item_num = 0; return; }
  size_t size = 0, num = 0;
  const uint8_t *psrc = (const uint8_t *)src;
  rmt_item32_t *pdest = dest;
  while (size < src_size && num < wanted_num) {
    for (int i = 7; i >= 0; i--) { pdest->val = ((*psrc >> i) & 1) ? PRISM_BIT1.val : PRISM_BIT0.val; pdest++; }
    num += 8; size++; psrc++;
  }
  *translated_size = size;
  *item_num = num;
}

class GoveePrismUsermod : public Usermod {
  private:
    bool     enabled     = true;
    int8_t   pin         = 16;
    uint8_t  slotOffset  = 18;     // slot of the first LED of the first lamp
    uint8_t  gain        = 25;     // channel current, NOT MORE than 25
    float    gammaExp    = 1.7f;
    bool     swapWhites  = false;  // swap WW / CW channels
    uint16_t refreshMs   = 25;     // ~40 fps, same as the stand-alone firmware

    bool     rmtReady    = false;
    int8_t   pinActive   = -1;
    rmt_channel_t ch     = RMT_CHANNEL_4;   // ch4 with 4 memory blocks (4..7): fewer refill interrupts, less risk of gaps when Wi-Fi is busy
    uint8_t  frame[PRISM_FRAME_LEN];
    uint32_t lastSend    = 0;

    static const char _name[];

    uint16_t lvl(uint8_t v, float k) const {
      if (v == 0 || k <= 0.0f) return 0;
      float x = (v / 255.0f) * k;
      return (uint16_t)(65535.0f * powf(x, gammaExp));
    }

    void put16(uint8_t *&p, uint16_t v) { *p++ = v >> 8; *p++ = v & 0xFF; }

    void stopRmt() {
      if (rmtReady) { rmt_driver_uninstall(ch); rmtReady = false; }
      if (pinActive >= 0) { PinManager::deallocatePin(pinActive, PinOwner::UM_Unspecified); pinActive = -1; }
    }

    void startRmt() {
      stopRmt();
      if (!enabled || pin < 0) return;
      if (!PinManager::allocatePin(pin, true, PinOwner::UM_Unspecified)) { DEBUG_PRINTLN(F("Prism: pin busy")); return; }
      pinActive = pin;
      rmt_config_t cfg = RMT_DEFAULT_CONFIG_TX((gpio_num_t)pin, ch);
      cfg.clk_div = 4;           // 80 MHz / 4 = 20 MHz
      cfg.mem_block_num = 4;
      if (rmt_config(&cfg) != ESP_OK || rmt_driver_install(ch, 0, 0) != ESP_OK) { stopRmt(); return; }
      rmt_translator_init(ch, prismTranslate);
      rmtReady = true;
    }

    void buildFrame() {
      uint8_t *p = frame;
      const uint8_t g = gain > 25 ? 25 : gain;
      const uint8_t hdr[PRISM_HDR] = {0xC8, 0x00, 0x00, 0xD8, g, g, g, g, g, 0x00, 0x20};
      memcpy(p, hdr, PRISM_HDR); p += PRISM_HDR;
      memset(p, 0, PRISM_SLOTS * 10);

      const float k = strip.getBrightness() / 255.0f;
      const uint8_t cct = strip.getMainSegment().currentCCT();   // 0 warm .. 255 cold
      const unsigned len = strip.getLengthTotal();
      for (unsigned i = 0; i < len; i++) {
        unsigned s = slotOffset + i;
        if (s >= PRISM_SLOTS) break;
        uint32_t c = strip.getPixelColor(i);
        uint8_t w = W(c);
        uint8_t ww = (uint16_t)w * (255 - cct) / 255;
        uint8_t cw = (uint16_t)w * cct / 255;
        if (swapWhites) { uint8_t t = ww; ww = cw; cw = t; }
        uint8_t *q = frame + PRISM_HDR + s * 10;
        put16(q, lvl(R(c), k)); put16(q, lvl(G(c), k)); put16(q, lvl(B(c), k));
        put16(q, lvl(ww, k));   put16(q, lvl(cw, k));
      }
    }

  public:
    void setup() override { startRmt(); }

    void connected() override {}

    void loop() override {
      if (!enabled || !rmtReady) return;
      uint32_t now = millis();
      if (now - lastSend < refreshMs) return;
      if (rmt_wait_tx_done(ch, 0) != ESP_OK) return;   // previous frame still going out
      lastSend = now;
      buildFrame();
      rmt_write_sample(ch, frame, PRISM_FRAME_LEN, false);   // async; next call waits ≥ 25 ms (reset gap ≥ 200 µs)
    }

    void addToConfig(JsonObject &root) override {
      JsonObject top = root.createNestedObject(FPSTR(_name));
      top["enabled"]     = enabled;
      top["pin"]         = pin;
      top["slotOffset"]  = slotOffset;
      top["gain"]        = gain;
      top["gamma"]       = gammaExp;
      top["swapWhites"]  = swapWhites;
      top["refreshMs"]   = refreshMs;
    }

    bool readFromConfig(JsonObject &root) override {
      JsonObject top = root[FPSTR(_name)];
      bool complete = !top.isNull();
      complete &= getJsonValue(top["enabled"], enabled, true);
      complete &= getJsonValue(top["pin"], pin, (int8_t)16);
      complete &= getJsonValue(top["slotOffset"], slotOffset, (uint8_t)18);
      complete &= getJsonValue(top["gain"], gain, (uint8_t)25);
      complete &= getJsonValue(top["gamma"], gammaExp, 1.7f);
      complete &= getJsonValue(top["swapWhites"], swapWhites, false);
      complete &= getJsonValue(top["refreshMs"], refreshMs, (uint16_t)25);
      if (gain > 25) gain = 25;
      if (gammaExp < 1.0f || gammaExp > 3.0f) gammaExp = 1.7f;
      if (refreshMs < 20) refreshMs = 20;
      if (pinActive >= 0 || rmtReady) startRmt();   // settings changed at runtime: re-init
      return complete;
    }

    void appendConfigData() override {
      oappend(F("addInfo('GoveePrism:pin',1,'lamps DIN (GPIO16 on the KB board)');"));
      oappend(F("addInfo('GoveePrism:gain',1,'max 25');"));
      oappend(F("addInfo('GoveePrism:slotOffset',1,'first lamp slot, 18');"));
    }

    void addToJsonInfo(JsonObject &root) override {
      JsonObject user = root["u"];
      if (user.isNull()) user = root.createNestedObject("u");
      JsonArray info = user.createNestedArray(FPSTR(_name));
      info.add(rmtReady ? F("output on GPIO") : F("off / pin busy"));
      if (rmtReady) info.add(pin);
    }
};

const char GoveePrismUsermod::_name[] PROGMEM = "GoveePrism";

static GoveePrismUsermod govee_prism;
REGISTER_USERMOD(govee_prism);
