#include "script_component.hpp"

if (!isServer) exitWith {};

addMissionEventHandler ["Map", {
    params ["_mapIsOpened"];
    if (!_mapIsOpened) exitWith {};
    if (isNil QUOTE(ADDON)) exitWith {};
    if (!(ADDON getVariable ["debug", false])) exitWith {};
    [ADDON, "debug", true] call ALIVE_fnc_minefields;
}];
