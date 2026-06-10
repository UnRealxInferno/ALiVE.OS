#include "\x\alive\addons\mil_minefields\script_component.hpp"
SCRIPT(minefieldsInit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_minefieldsInit
Description:
Module init entry point called by Eden on mission start.

Parameters:
_this select 0: OBJECT - Logic reference from Eden

Returns:
Nil
---------------------------------------------------------------------------- */

private ["_logic"];

PARAMS_1(_logic);

ASSERT_DEFINED("ALIVE_fnc_minefields", "Main function missing");

[_logic, "init"] call ALIVE_fnc_minefields;
