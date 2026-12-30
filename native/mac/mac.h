#pragma once
#include <functional>

// the room is no app of its own in the Dock, opening Music Room again should show the settings
void hideFromDock(const std::function<void()> &opened);
void showInDock();
