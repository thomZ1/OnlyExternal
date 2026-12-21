#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef struct {
    uint32_t panel;
    unsigned active, trusted, automatic, manualOnly;
    bool supported, blocked, paused;
} Layout;

// Only a verified display can initiate an unattended switch. A manual-only
// display does not prevent a second, opted-in display from initiating one.
static inline bool canSwitch(Layout s) {
    return s.panel && s.active && s.supported && !s.paused;
}
static inline bool shouldSwitch(Layout s, bool enabled, bool override, int stable) {
    return canSwitch(s) && !s.blocked && enabled && !override &&
           s.automatic && stable >= 3;
}
static inline bool keepOff(Layout s, bool trial, bool guardAlive) {
    return !s.panel && !s.paused && guardAlive && s.active &&
           (trial || s.trusted);
}
