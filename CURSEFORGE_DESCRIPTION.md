# Simple Arsenal Swap

Swap between two weapon, shield, or off-hand combinations with one hotkey.

Supports Classic Era, Hardcore, TBC Classic Anniversary, and World of Warcraft:
Forever (1.60.1). Forever live testing was confirmed by the maintainer.

## Simple setup

1. Open the window with `/sas`.
2. Drag items into Arsenal A and Arsenal B.
3. Optionally rename either arsenal.
4. Choose a hotkey. If it is already used, confirm before replacing it.
5. Press it to swap, then press it again to swap back.

A green on-screen message confirms the arsenal that was successfully equipped.
Uncheck **Show swap notifications** in `/sas` to hide it. This preference is saved
per character.

Simple Arsenal Swap supports combinations such as:

- one-handed weapon + shield and a two-handed weapon;
- two different two-handed weapons;
- two dual-wield pairs;
- weapons with shields or held-in-off-hand items.

The addon is intentionally focused. It does not manage armor sets, action bars,
stances, rotations, or automatic swaps.

## Commands

- `/sas` — open settings
- `/sas status` — show the current state
- `/sas help` — show command help

Every swap requires a real key press and remains subject to World of Warcraft's
normal combat, casting, cooldown, item-lock, and bag-space rules.
