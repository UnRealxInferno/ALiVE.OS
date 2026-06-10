#include "\x\alive\addons\mil_minefields\script_component.hpp"
SCRIPT(minefieldsSaveData);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_minefieldsSaveData

Description:
Saves minefield state (including which mines have been detonated) to the
ALiVE persistence backend. Server-only.

Parameters:
none

Returns:
Array - [Boolean success, Array messages]
---------------------------------------------------------------------------- */

private ["_result","_data","_async","_missionName","_message","_messages","_saveResult"];

if !(isServer && {!(isNil "ALIVE_sys_data")} && {!(ALIVE_sys_data_DISABLED)}) exitWith {false};

if !(ALIVE_mil_minefields getVariable ["persistence", false]) exitWith {
    ["ALiVE Minefields - Persistence not enabled, skipping save"] call ALiVE_fnc_dump;
};

_async = false;
_missionName = [missionName, "%20", "-"] call CBA_fnc_replace;
_missionName = format ["%1_%2", ALIVE_sys_data_GROUP_ID, _missionName];

_data = [MOD(MIL_MINEFIELDS), "state"] call ALIVE_fnc_minefields;

if (count (_data select 1) == 0) exitWith {
    ["ALiVE Minefields - Save has no entries, skipping"] call ALIVE_fnc_dump;
};

_result = [false, []];
_message = format ["ALiVE Minefields - Preparing to save %1 fields", count (_data select 1)];
_messages = _result select 1;
_messages pushBack _message;

if (isNil QGVAR(DATAHANDLER)) then {
    GVAR(DATAHANDLER) = [nil, "create"] call ALIVE_fnc_Data;
    [GVAR(DATAHANDLER), "storeType", true] call ALIVE_fnc_Data;
};

_saveResult = [GVAR(DATAHANDLER), "bulkSave", ["mil_minefields", _data, _missionName, _async]] call ALIVE_fnc_Data;
_result set [0, _saveResult];

_message = format ["ALiVE Minefields - Save result: %1", _saveResult];
(_result select 1) pushBack _message;

_result
