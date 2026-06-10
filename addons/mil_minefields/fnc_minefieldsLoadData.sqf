#include "\x\alive\addons\mil_minefields\script_component.hpp"
SCRIPT(minefieldsLoadData);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_minefieldsLoadData

Description:
Loads persisted minefield state from the ALiVE persistence backend.
Server-only.

Parameters:
none

Returns:
Hash - minefield store, or Boolean false on failure/no data
---------------------------------------------------------------------------- */

if !(isServer && {!(isNil "ALIVE_sys_data")} && {!(ALIVE_sys_data_DISABLED)}) exitWith {false};

private ["_data"];

_async = false;
_missionName = [missionName, "%20", "-"] call CBA_fnc_replace;
_missionName = format ["%1_%2", ALIVE_sys_data_GROUP_ID, _missionName];

if (isNil QGVAR(DATAHANDLER)) then {
    GVAR(DATAHANDLER) = [nil, "create"] call ALIVE_fnc_Data;
    [GVAR(DATAHANDLER), "storeType", true] call ALIVE_fnc_Data;
};

_data = [GVAR(DATAHANDLER), "bulkLoad", ["mil_minefields", _missionName, _async]] call ALIVE_fnc_Data;

if !(typeName _data == "BOOL") then {
    if !(isNil QUOTE(ADDON)) then {
        [ADDON, "convertData", _data] call ALIVE_fnc_minefields;
    };
};

_data
