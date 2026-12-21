#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef struct {
    uint32_t panel;
    unsigned active, trusted, automatic, manualOnly;
    bool supported, blocked, paused, sleepingOutput;
} Layout;

// Only a verified display can initiate an unattended switch. A manual-only
// display does not prevent a second, opted-in display from initiating one.
static inline bool canSwitch(Layout s) {
    // Display sleep blocks a new disconnect, but should not wake an already
    // connected external desktop. Session sleep is handled separately.
    return s.panel && s.active && s.supported && !s.paused && !s.sleepingOutput;
}
static inline bool shouldSwitch(Layout s, bool enabled, bool override, int stable) {
    return canSwitch(s) && !s.blocked && enabled && !override &&
           s.automatic && stable >= 3;
}
static inline bool keepOff(Layout s, bool trial, bool guardAlive) {
    return !s.panel && !s.paused && guardAlive && s.active &&
           (trial || s.trusted);
}
