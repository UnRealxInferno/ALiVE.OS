#include "\x\alive\addons\mil_minefields\script_component.hpp"
SCRIPT(minefields);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_minefields
Description:
Dynamic minefield placement module. Intelligently places minefields across
the map based on user-defined count, radius, mine classnames, and placement
type weights (roads / urban / rural). Mines are dynamically simulated via
proximity triggers for performance. Virtual AI commander profiles that cross
minefields belonging to an enemy side take damage. State persists in the
ALiVE save loop.

Parameters:
Object  - Logic reference
String  - Operation
Any     - Arguments

Returns:
Any - Result of operation

Attributes (Eden):
Boolean - debug              - Enable debug map markers
Boolean - persistence        - Persist minefield state across sessions
String  - side               - Owning side ("EAST"/"WEST"/"GUER") - exempt from attrition
Array   - taor               - Territory of operations markers (CSV string)
Array   - blacklist          - Blacklisted area markers (CSV string)
Scalar  - minefieldCount     - Number of minefields to place
Scalar  - minefieldRadius    - Radius of each field in metres
Scalar  - mineDensity        - Number of mines per field
Array   - mineClasses        - CSV classnames of mines to place
Scalar  - placementRoads     - Relative weight for road placement (0-100)
Scalar  - placementUrban     - Relative weight for urban placement (0-100)
Scalar  - placementRural     - Relative weight for rural placement (0-100)
Boolean - virtualAttrition   - Whether virtual profiles take mine damage
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_minefields

#define DEFAULT_DEBUG false
#define DEFAULT_PERSISTENCE false
#define DEFAULT_SIDE "EAST"
#define DEFAULT_TAOR []
#define DEFAULT_BLACKLIST []
#define DEFAULT_FIELD_COUNT 10
#define DEFAULT_FIELD_RADIUS 100
#define DEFAULT_MINE_DENSITY 30
#define DEFAULT_MINE_CLASSES ["ATMine","APERSMine","APERSBoundingMine"]
#define DEFAULT_PLACEMENT_ROADS 33
#define DEFAULT_PLACEMENT_URBAN 33
#define DEFAULT_PLACEMENT_RURAL 34
#define DEFAULT_VIRTUAL_ATTRITION true

private ["_logic","_operation","_args","_result"];

TRACE_1("minefields - input",_this);

params [
    ["_logic", objNull, [objNull]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];

_result = true;

switch(_operation) do {

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };

    // -------------------------------------------------------------------------
    case "create": {
        if (isServer) then {
            if !(isNil QUOTE(ADDON)) then {
                _logic = ADDON;
                ERROR_WITH_TITLE(str _logic, "ALiVE Minefields - only one module may be placed!");
            } else {
                _logic = (createGroup sideLogic) createUnit [QUOTE(ADDON), [0,0], [], 0, "NONE"];
                ADDON = _logic;
            };
            PublicVariable QUOTE(ADDON);
        };

        waitUntil {!isNil QUOTE(ADDON)};
        _logic = ADDON;

        _logic setVariable ["super", SUPERCLASS];
        _logic setVariable ["class", MAINCLASS];

        _args = _logic;
    };

    // -------------------------------------------------------------------------
    case "init": {
        if (isServer && !(isNil QUOTE(ADDON))) exitWith {
            ERROR_WITH_TITLE(str _logic, "ALiVE Minefields - already initialised!");
        };

        if (isServer) then {
            private ["_debug","_taor","_blacklist"];

            if (!(["ALiVE_require"] call ALiVE_fnc_isModuleavailable)) exitWith {
                ["ALiVE Minefields - Please include the Requires ALiVE module!"] call ALIVE_fnc_dumpR;
            };

            ADDON = _logic;
            GVAR(STORE) = [] call ALIVE_fnc_hashCreate;
            GVAR(Loaded) = false;

            ADDON setVariable ["super", SUPERCLASS];
            ADDON setVariable ["class", MAINCLASS];
            ADDON setVariable ["init", true, true];

            [ADDON, "debug",            _logic getVariable ["debug",            DEFAULT_DEBUG]]            call MAINCLASS;
            [ADDON, "persistence",      _logic getVariable ["persistence",      DEFAULT_PERSISTENCE]]      call MAINCLASS;
            [ADDON, "side",             _logic getVariable ["side",             DEFAULT_SIDE]]             call MAINCLASS;
            [ADDON, "taor",             _logic getVariable ["taor",             DEFAULT_TAOR]]             call MAINCLASS;
            [ADDON, "blacklist",        _logic getVariable ["blacklist",        DEFAULT_BLACKLIST]]        call MAINCLASS;
            [ADDON, "minefieldCount",   _logic getVariable ["minefieldCount",   DEFAULT_FIELD_COUNT]]      call MAINCLASS;
            [ADDON, "minefieldRadius",  _logic getVariable ["minefieldRadius",  DEFAULT_FIELD_RADIUS]]     call MAINCLASS;
            [ADDON, "mineDensity",      _logic getVariable ["mineDensity",      DEFAULT_MINE_DENSITY]]     call MAINCLASS;
            [ADDON, "mineClasses",      _logic getVariable ["mineClasses",      DEFAULT_MINE_CLASSES]]     call MAINCLASS;
            [ADDON, "placementRoads",   _logic getVariable ["placementRoads",   DEFAULT_PLACEMENT_ROADS]]  call MAINCLASS;
            [ADDON, "placementUrban",   _logic getVariable ["placementUrban",   DEFAULT_PLACEMENT_URBAN]]  call MAINCLASS;
            [ADDON, "placementRural",   _logic getVariable ["placementRural",   DEFAULT_PLACEMENT_RURAL]]  call MAINCLASS;
            [ADDON, "virtualAttrition", _logic getVariable ["virtualAttrition", DEFAULT_VIRTUAL_ATTRITION]] call MAINCLASS;

            {_x setMarkerAlpha 0} forEach ([_logic, "taor"] call MAINCLASS);
            {_x setMarkerAlpha 0} forEach ([_logic, "blacklist"] call MAINCLASS);

            PublicVariable QUOTE(ADDON);

            if ([_logic, "persistence"] call MAINCLASS) then {
                if ([QMOD(SYS_DATA)] call ALiVE_fnc_isModuleAvailable) then {
                    waitUntil {!isNil QMOD(SYS_DATA) && {MOD(SYS_DATA) getVariable ["startupComplete", false]}};
                };
                private _state = [_logic, "load"] call MAINCLASS;
                if (typeName _state != "BOOL") then {
                    GVAR(STORE) = _state;
                    GVAR(Loaded) = true;
                    [_logic, "restoreTriggers"] call MAINCLASS;
                    if ([_logic, "debug"] call MAINCLASS) then {
                        ["ALiVE Minefields - Loaded %1 fields from database", count (GVAR(STORE) select 1)] call ALiVE_fnc_dump;
                    };
                } else {
                    ["ALiVE Minefields - No persisted data found, placing fresh minefields"] call ALiVE_fnc_dump;
                };
            };

            [_logic, "start"] call MAINCLASS;
        };

        waitUntil {!isNil QUOTE(ADDON)};
        waitUntil {ADDON getVariable ["init", false]};

        _result = ADDON;
    };

    // -------------------------------------------------------------------------
    case "start": {
        if (isServer) then {
            private ["_debug","_taor","_blacklist","_fieldCount","_fieldRadius","_density",
                     "_mineClasses","_wRoads","_wUrban","_wRural","_wTotal",
                     "_mapInfo","_mapCenter","_mapRadius","_urbanClusters"];

            _debug        = [_logic, "debug"]           call MAINCLASS;
            _taor         = [_logic, "taor"]            call MAINCLASS;
            _blacklist    = [_logic, "blacklist"]        call MAINCLASS;
            _fieldCount   = [_logic, "minefieldCount"]  call MAINCLASS;
            _fieldRadius  = [_logic, "minefieldRadius"] call MAINCLASS;
            _density      = [_logic, "mineDensity"]     call MAINCLASS;
            _mineClasses  = [_logic, "mineClasses"]     call MAINCLASS;
            _wRoads       = [_logic, "placementRoads"]  call MAINCLASS;
            _wUrban       = [_logic, "placementUrban"]  call MAINCLASS;
            _wRural       = [_logic, "placementRural"]  call MAINCLASS;
            _wTotal       = _wRoads + _wUrban + _wRural;
            if (_wTotal <= 0) then { _wTotal = 1; _wRural = 1; };

            _mapInfo   = [] call ALIVE_fnc_getMapInfo;
            _mapCenter = _mapInfo select 0;
            _mapRadius = _mapInfo select 2;

            if (_debug) then {
                ["ALiVE Minefields - Starting placement: %1 fields, weights roads=%2 urban=%3 rural=%4",
                    _fieldCount, _wRoads, _wUrban, _wRural] call ALiVE_fnc_dump;
            };

            // Build urban cluster list (same pipeline as mil_ied / mil_placement)
            _urbanClusters = [];
            if (_wUrban > 0) then {
                call ALiVE_fnc_staticDataHandler;
                if (!isNil "ALIVE_civilianSettlementBuildingTypes" && {count ALIVE_civilianSettlementBuildingTypes > 0}) then {
                    private _raw = [ALIVE_civilianSettlementBuildingTypes] call ALIVE_fnc_findTargets;
                    _urbanClusters = [_raw] call ALIVE_fnc_consolidateClusters;
                };
                // Filter by TAOR / blacklist
                if (count _taor > 0) then {
                    _urbanClusters = _urbanClusters select {
                        private _cp = [_x, "center"] call ALIVE_fnc_cluster;
                        ({[_cp, _x] call ALiVE_fnc_inArea} count _taor) > 0
                    };
                };
                if (count _blacklist > 0) then {
                    _urbanClusters = _urbanClusters select {
                        private _cp = [_x, "center"] call ALIVE_fnc_cluster;
                        ({[_cp, _x] call ALiVE_fnc_inArea} count _blacklist) == 0
                    };
                };
            };

            // Helper: random position within TAOR or full map
            private _fnRandPos = {
                private _pos = [];
                if (count _taor > 0) then {
                    private _m = selectRandom _taor;
                    private _mp = markerPos _m;
                    private _ms = markerSize _m;
                    _pos = [
                        (_mp select 0) + (random (2 * (_ms select 0))) - (_ms select 0),
                        (_mp select 1) + (random (2 * (_ms select 1))) - (_ms select 1),
                        0
                    ];
                } else {
                    _pos = [
                        (_mapCenter select 0) + (random (2*_mapRadius)) - _mapRadius,
                        (_mapCenter select 1) + (random (2*_mapRadius)) - _mapRadius,
                        0
                    ];
                };
                _pos
            };

            // Helper: validate position (not water, not extreme slope)
            private _fnValidPos = {
                params ["_p"];
                if (surfaceIsWater _p) exitWith {false};
                private _h0 = getTerrainHeightASL _p;
                private _h1 = getTerrainHeightASL [(_p select 0) + 10, _p select 1, 0];
                private _h2 = getTerrainHeightASL [(_p select 0), (_p select 1) + 10, 0];
                if (abs (_h1 - _h0) > 4 || abs (_h2 - _h0) > 4) exitWith {false};
                true
            };

            // Helper: blacklist check
            private _fnInBounds = {
                params ["_p"];
                if (count _taor > 0) then {
                    if ({[_p, _x] call ALiVE_fnc_inArea} count _taor == 0) exitWith {false};
                };
                if (count _blacklist > 0) then {
                    if ({[_p, _x] call ALiVE_fnc_inArea} count _blacklist > 0) exitWith {false};
                };
                true
            };

            // Skip placement if already loaded from persistence
            if (!GVAR(Loaded)) then {
                for "_i" from 1 to _fieldCount do {
                    private _roll = random _wTotal;
                    private _type = "rural";
                    if (_roll < _wRoads) then { _type = "road"; } else {
                        if (_roll < (_wRoads + _wUrban)) then { _type = "urban"; };
                    };

                    private _center = [];
                    private _attempts = 0;

                    // Resolve center position by type
                    switch (_type) do {
                        case "road": {
                            while {count _center == 0 && _attempts < 20} do {
                                private _candidate = call _fnRandPos;
                                private _snapped = [_candidate, 3000] call ALIVE_fnc_getClosestRoad;
                                if ([_snapped] call _fnInBounds && [_snapped] call _fnValidPos) then {
                                    _center = _snapped;
                                };
                                _attempts = _attempts + 1;
                            };
                        };
                        case "urban": {
                            if (count _urbanClusters > 0) then {
                                while {count _center == 0 && _attempts < 20} do {
                                    private _cluster = selectRandom _urbanClusters;
                                    private _cp = [_cluster, "center"] call ALIVE_fnc_cluster;
                                    private _cr = [_cluster, "size"] call ALIVE_fnc_cluster;
                                    // Place at cluster edge/perimeter
                                    private _angle = random 360;
                                    private _edgeDist = _cr * (0.5 + random 0.5);
                                    private _candidate = [
                                        (_cp select 0) + _edgeDist * sin _angle,
                                        (_cp select 1) + _edgeDist * cos _angle,
                                        0
                                    ];
                                    if ([_candidate] call _fnInBounds && [_candidate] call _fnValidPos) then {
                                        _center = _candidate;
                                    };
                                    _attempts = _attempts + 1;
                                };
                            };
                            // Fallback to rural if no urban clusters available
                            if (count _center == 0) then { _type = "rural"; };
                        };
                    };

                    if (_type == "rural") then {
                        while {count _center == 0 && _attempts < 30} do {
                            private _candidate = call _fnRandPos;
                            if ([_candidate] call _fnInBounds && [_candidate] call _fnValidPos) then {
                                // Ensure it's not too close to a road (> 150m) or urban cluster (> 300m)
                                private _nearRoads = _candidate nearRoads 150;
                                if (count _nearRoads == 0) then {
                                    private _nearUrban = _urbanClusters select {
                                        ([_x, "center"] call ALIVE_fnc_cluster) distance2D _candidate < 300
                                    };
                                    if (count _nearUrban == 0) then {
                                        _center = _candidate;
                                    };
                                };
                            };
                            _attempts = _attempts + 1;
                        };
                    };

                    // Could not find valid position after attempts - skip this field
                    if (count _center == 0) then {
                        if (_debug) then {
                            ["ALiVE Minefields - Could not find valid %1 position for field %2, skipping", _type, _i] call ALiVE_fnc_dump;
                        };
                        _i = _i; // no-op; continue loop
                    } else {
                        // Generate mine positions scattered within the field radius
                        private _positions = [];
                        for "_m" from 1 to _density do {
                            private _angle = random 360;
                            private _dist  = random _fieldRadius;
                            private _mp = [
                                (_center select 0) + _dist * sin _angle,
                                (_center select 1) + _dist * cos _angle,
                                0
                            ];
                            _positions pushBack _mp;
                        };

                        private _fieldID = format ["mf_%1_%2", _i, floor (random 9999)];
                        private _fieldData = [] call ALIVE_fnc_hashCreate;
                        [_fieldData, "center",       _center]                    call ALIVE_fnc_hashSet;
                        [_fieldData, "radius",       _fieldRadius]               call ALIVE_fnc_hashSet;
                        [_fieldData, "type",         _type]                      call ALIVE_fnc_hashSet;
                        [_fieldData, "classnames",   _mineClasses]               call ALIVE_fnc_hashSet;
                        [_fieldData, "positions",    _positions]                 call ALIVE_fnc_hashSet;
                        private _allIdx = [];
                        for "_k" from 0 to (count _positions - 1) do { _allIdx pushBack _k; };
                        [_fieldData, "remainingIdx", _allIdx] call ALIVE_fnc_hashSet;

                        [GVAR(STORE), _fieldID, _fieldData] call ALIVE_fnc_hashSet;

                        [_logic, "setupFieldTrigger", [_fieldID, _center, _fieldRadius]] call MAINCLASS;

                        if (_debug) then {
                            ["ALiVE Minefields - Placed %1 field #%2 at %3 with %4 mines",
                                _type, _fieldID, _center, _density] call ALiVE_fnc_dump;
                        };
                    };
                };
            }; // end !GVAR(Loaded)

            // Start virtual attrition monitor if requested
            if ([_logic, "virtualAttrition"] call MAINCLASS) then {
                [_logic, "startAttritionLoop"] call MAINCLASS;
            };

            if (_debug) then {
                [_logic, "createMarkers"] call MAINCLASS;
                ["ALiVE Minefields - Startup complete, %1 fields active",
                    count (GVAR(STORE) select 1)] call ALiVE_fnc_dump;
            };

            _logic setVariable ["startupComplete", true];
        };
    };

    // -------------------------------------------------------------------------
    case "setupFieldTrigger": {
        private ["_fieldID","_center","_radius","_spawnRadius"];
        _args params ["_fieldID", "_center", "_radius"];
        _spawnRadius = _radius + 300;

        private _trg = createTrigger ["EmptyDetector", _center];
        _trg setTriggerArea [_spawnRadius, _spawnRadius, 0, false];
        _trg setTriggerActivation ["ANY", "PRESENT", false];
        _trg setTriggerStatements [
            format ["this && ({((_x in thisList) || ((vehicle _x) in thisList)) && ((getposATL (vehicle _x)) select 2 < 25)} count ([] call BIS_fnc_listPlayers) > 0)"],
            format ["[ALIVE_mil_minefields,'createPhysicalMinefield','%1'] call ALIVE_fnc_minefields", _fieldID],
            format ["[ALIVE_mil_minefields,'removePhysicalMinefield','%1'] call ALIVE_fnc_minefields", _fieldID]
        ];

        // Store trigger reference for cleanup
        private _field = [GVAR(STORE), _fieldID] call ALIVE_fnc_hashGet;
        if (!isNil "_field") then {
            [_field, "triggerObj", _trg] call ALIVE_fnc_hashSet;
        };
    };

    // -------------------------------------------------------------------------
    case "createPhysicalMinefield": {
        if (!isServer) exitWith {};
        private _fieldID = _args;
        private _field = [GVAR(STORE), _fieldID] call ALIVE_fnc_hashGet;
        if (isNil "_field") exitWith {};

        // Already spawned?
        private _existing = [_field, "physicalMines", []] call ALIVE_fnc_hashGet;
        if (count _existing > 0) exitWith {};

        private _classnames    = [_field, "classnames"]   call ALIVE_fnc_hashGet;
        private _allPositions  = [_field, "positions"]    call ALIVE_fnc_hashGet;
        private _remainingIdx  = [_field, "remainingIdx"] call ALIVE_fnc_hashGet;
        private _spawned = [];

        {
            private _idx = _x;
            private _pos = _allPositions select _idx;
            private _cls = selectRandom _classnames;
            private _mine = createMine [_cls, _pos, [], 0];
            _mine enableDynamicSimulation true;
            _spawned pushBack _mine;
        } forEach _remainingIdx;

        [_field, "physicalMines", _spawned] call ALIVE_fnc_hashSet;

        if ([_logic, "debug"] call MAINCLASS) then {
            ["ALiVE Minefields - Spawned %1 physical mines for field %2",
                count _spawned, _fieldID] call ALiVE_fnc_dump;
        };
    };

    // -------------------------------------------------------------------------
    case "removePhysicalMinefield": {
        if (!isServer) exitWith {};
        private _fieldID = _args;
        private _field = [GVAR(STORE), _fieldID] call ALIVE_fnc_hashGet;
        if (isNil "_field") exitWith {};

        private _allPositions = [_field, "positions"]    call ALIVE_fnc_hashGet;
        private _remainingIdx = [_field, "remainingIdx"] call ALIVE_fnc_hashGet;
        private _spawned      = [_field, "physicalMines", []] call ALIVE_fnc_hashGet;

        // Rebuild remaining idx from mine objects that are still alive (un-detonated)
        private _newRemaining = [];
        for "_mIdx" from 0 to (count _spawned - 1) do {
            private _mineObj = _spawned select _mIdx;
            private _srcIdx  = _remainingIdx select _mIdx;
            if (!isNil "_mineObj" && {alive _mineObj}) then {
                _newRemaining pushBack _srcIdx;
                deleteVehicle _mineObj;
            };
        };

        [_field, "remainingIdx",  _newRemaining] call ALIVE_fnc_hashSet;
        [_field, "physicalMines", []]            call ALIVE_fnc_hashSet;

        if ([_logic, "debug"] call MAINCLASS) then {
            ["ALiVE Minefields - Despawned field %1, %2 mines remaining",
                _fieldID, count _newRemaining] call ALiVE_fnc_dump;
        };
    };

    // -------------------------------------------------------------------------
    case "restoreTriggers": {
        // Re-create proximity triggers for each persisted field
        private _restoreFn = {
            if (_key in ["_id","_rev"]) exitWith {};
            private _center = [_value, "center"]      call ALIVE_fnc_hashGet;
            private _radius = [_value, "radius"]      call ALIVE_fnc_hashGet;
            private _remaining = [_value, "remainingIdx"] call ALIVE_fnc_hashGet;
            if (count _remaining == 0) exitWith {}; // exhausted field - no trigger needed
            [ALIVE_mil_minefields, "setupFieldTrigger", [_key, _center, _radius]] call ALIVE_fnc_minefields;
        };
        [GVAR(STORE), _restoreFn] call CBA_fnc_hashEachPair;
    };

    // -------------------------------------------------------------------------
    case "startAttritionLoop": {
        // Server-side loop: every 30s apply damage to virtual profiles inside fields
        if (!isServer) exitWith {};
        private _minesSide = [_logic, "side"] call MAINCLASS;

        [_logic, _minesSide] spawn {
            params [["_logic", objNull], ["_minesSide", "EAST"]];

            // Wait for startup to complete
            waitUntil {!isNil "ALIVE_mil_minefields" && {ALIVE_mil_minefields getVariable ["startupComplete", false]}};

            while {!isNil "ALIVE_mil_minefields"} do {
                sleep 30;

                if (isNil "ALIVE_profileHandler") then { sleep 10; continue };

                private _profiles = [ALIVE_profileHandler, "getProfiles"] call ALIVE_fnc_profileHandler;
                if (isNil "_profiles" || {typeName _profiles != "ARRAY"} || {count _profiles < 3}) then { continue };

                private _profileKeys = _profiles select 1;
                private _profileVals = _profiles select 2;

                {
                    private _profileID = _profileKeys select _foreachIndex;
                    if (_profileID in ["_id","_rev"]) then { continue };

                    private _profile = _profileVals select _foreachIndex;
                    private _active = [_profile, "active"] call ALIVE_fnc_hashGet;
                    if (_active) then { continue }; // spawned units handled by engine

                    private _pType = [_profile, "type"] call ALIVE_fnc_hashGet;
                    if (_pType != "entity") then { continue };

                    private _pSide = [_profile, "side"] call ALIVE_fnc_hashGet;
                    if (_pSide == _minesSide) then { continue }; // owning side exempt

                    private _pPos = [_profile, "position"] call ALIVE_fnc_hashGet;
                    if (isNil "_pPos" || {count _pPos < 2}) then { continue };

                    // Check each field; _pPos captured from enclosing forEach scope
                    private _localPos = _pPos;
                    private _localProfile = _profile;
                    private _checkFn = {
                        if (_key in ["_id","_rev"]) exitWith {};
                        private _field = _value;
                        private _center    = [_field, "center"]       call ALIVE_fnc_hashGet;
                        private _radius    = [_field, "radius"]       call ALIVE_fnc_hashGet;
                        private _remaining = +([_field, "remainingIdx"] call ALIVE_fnc_hashGet);

                        if (count _remaining == 0) exitWith {};
                        if (_localPos distance2D _center > _radius) exitWith {};

                        // Profile is inside field - probabilistic hit based on mine density
                        private _allPositions = [_field, "positions"] call ALIVE_fnc_hashGet;
                        private _hitChance = (count _remaining) / ((count _allPositions) max 1);
                        if (random 1 > _hitChance) exitWith {};

                        // Apply damage using same pattern as fnc_profileSimulator.sqf
                        private _health = +([_localProfile, "damages"] call ALIVE_fnc_hashGet);
                        if (count _health > 0) then {
                            private _unitCount = count _health;
                            private _idx = floor random _unitCount;
                            private _dmg = (_health select _idx) + (random [0.4, 0.7, 1.5]);
                            if (_dmg >= 1) then {
                                [_localProfile, "removeUnit", _idx] call ALIVE_fnc_profileEntity;
                                _health deleteAt _idx;
                            } else {
                                _health set [_idx, _dmg];
                            };
                            [_localProfile, "damages", _health] call ALIVE_fnc_hashSet;
                        };

                        // Consume one mine from remaining
                        _remaining deleteAt (floor random (count _remaining));
                        [_field, "remainingIdx", _remaining] call ALIVE_fnc_hashSet;

                    }; // _checkFn

                    [ALIVE_mil_minefields_STORE, _checkFn] call CBA_fnc_hashEachPair;

                } forEach _profileKeys;

            }; // while loop
        };
    };

    // -------------------------------------------------------------------------
    case "state": {
        if ((isNil "_args") || {!isServer}) exitWith {
            _result = GVAR(STORE);
        };
        _result = GVAR(STORE);
    };

    case "load": {
        _result = call ALIVE_fnc_minefieldsLoadData;
    };

    case "convertData": {
        // Fix CouchDB scalar-as-string for numeric fields per field hash
        private _fixFn = {
            if (_key in ["_id","_rev"]) exitWith {};
            private _field = _value;

            // radius is a scalar - coerce if string
            private _r = [_field, "radius"] call ALIVE_fnc_hashGet;
            if (typeName _r == "STRING") then {
                [_field, "radius", parseNumber _r] call ALIVE_fnc_hashSet;
            };

            // remainingIdx: array of scalars
            private _ri = [_field, "remainingIdx"] call ALIVE_fnc_hashGet;
            if (!isNil "_ri" && {typeName _ri == "ARRAY"}) then {
                _ri = _ri apply {if (typeName _x == "STRING") then {parseNumber _x} else {_x}};
                [_field, "remainingIdx", _ri] call ALIVE_fnc_hashSet;
            };
        };
        [_args, _fixFn] call CBA_fnc_hashEachPair;
        _result = _args;
    };

    // -------------------------------------------------------------------------
    case "debug": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["debug", _args, true];
        } else { _args = _logic getVariable ["debug", false]; };
        if (typeName _args == "STRING") then {
            _args = (_args in ["1","true"]);
            _logic setVariable ["debug", _args, true];
        };
        if (typeName _args == "SCALAR") then {
            _args = _args > 0;
            _logic setVariable ["debug", _args, true];
        };
        ASSERT_TRUE(typeName _args == "BOOL", str _args);

        [_logic, "deleteMarkers"] call MAINCLASS;
        if (_args) then {
            [_logic, "createMarkers"] call MAINCLASS;
        };
        _result = _args;
    };

    case "createMarkers": {
        private _markers = [];
        private _mkFn = {
            if (_key in ["_id","_rev"]) exitWith {};
            private _center = [_value, "center"] call ALIVE_fnc_hashGet;
            private _radius = [_value, "radius"] call ALIVE_fnc_hashGet;
            private _type   = [_value, "type"]   call ALIVE_fnc_hashGet;
            private _rem    = count ([_value, "remainingIdx"] call ALIVE_fnc_hashGet);
            private _col = switch (_type) do {
                case "road":  {"ColorYellow"};
                case "urban": {"ColorOrange"};
                default       {"ColorGreen"};
            };
            private _mName = format ["mf_mk_%1_%2", _key, floor random 9999];
            private _m = [_mName, _center, "Ellipse", [_radius, _radius],
                "TEXT:", format ["Minefield (%1) %2 mines", _type, _rem],
                "COLOR:", _col, "BRUSH:", "Border", "GLOBAL"] call CBA_fnc_createMarker;
            _markers pushBack _m;
        };
        [GVAR(STORE), _mkFn] call CBA_fnc_hashEachPair;
        _logic setVariable ["debugMarkers", _markers];
    };

    case "deleteMarkers": {
        {[_x] call CBA_fnc_deleteEntity} forEach (_logic getVariable ["debugMarkers", []]);
        _logic setVariable ["debugMarkers", []];
    };

    // -------------------------------------------------------------------------
    case "destroy": {
        if (isServer) then {
            [_logic, "deleteMarkers"] call MAINCLASS;
            _logic setVariable ["super", nil];
            _logic setVariable ["class", nil];
            _logic setVariable ["init",  nil];
            ADDON = _logic;
            publicVariable QUOTE(ADDON);
        };
    };

    // ---- Attribute getter/setters -------------------------------------------
    case "persistence": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["persistence", _args];
        } else { _args = _logic getVariable ["persistence", false]; };
        if (typeName _args == "STRING") then {
            _args = (_args in ["1","true"]);
            _logic setVariable ["persistence", _args];
        };
        if (typeName _args == "SCALAR") then {
            _args = _args > 0;
            _logic setVariable ["persistence", _args];
        };
        _result = _args;
    };

    case "side": {
        if (typeName _args == "STRING" && {_args != ""}) then {
            _logic setVariable ["side", _args];
        };
        _result = _logic getVariable ["side", DEFAULT_SIDE];
    };

    case "taor": {
        if (typeName _args == "STRING") then {
            _args = [_args, " ", ""] call CBA_fnc_replace;
            _args = [_args, ","] call CBA_fnc_split;
        };
        if (typeName _args == "ARRAY") then {
            _logic setVariable ["taor", _args];
        };
        _result = _logic getVariable ["taor", DEFAULT_TAOR];
    };

    case "blacklist": {
        if (typeName _args == "STRING") then {
            _args = [_args, " ", ""] call CBA_fnc_replace;
            _args = [_args, ","] call CBA_fnc_split;
        };
        if (typeName _args == "ARRAY") then {
            _logic setVariable ["blacklist", _args];
        };
        _result = _logic getVariable ["blacklist", DEFAULT_BLACKLIST];
    };

    case "mineClasses": {
        if (typeName _args == "STRING") then {
            _args = [_args, " ", ""] call CBA_fnc_replace;
            _args = [_args, ","] call CBA_fnc_split;
        };
        if (typeName _args == "ARRAY" && {count _args > 0}) then {
            _logic setVariable ["mineClasses", _args];
        };
        _result = _logic getVariable ["mineClasses", DEFAULT_MINE_CLASSES];
    };

    case "minefieldCount": {
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["minefieldCount", _args];
        } else { _args = _logic getVariable ["minefieldCount", DEFAULT_FIELD_COUNT]; };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["minefieldCount", _args];
        };
        _result = _args;
    };

    case "minefieldRadius": {
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["minefieldRadius", _args];
        } else { _args = _logic getVariable ["minefieldRadius", DEFAULT_FIELD_RADIUS]; };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["minefieldRadius", _args];
        };
        _result = _args;
    };

    case "mineDensity": {
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["mineDensity", _args];
        } else { _args = _logic getVariable ["mineDensity", DEFAULT_MINE_DENSITY]; };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["mineDensity", _args];
        };
        _result = _args;
    };

    case "placementRoads": {
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["placementRoads", _args];
        } else { _args = _logic getVariable ["placementRoads", DEFAULT_PLACEMENT_ROADS]; };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["placementRoads", _args];
        };
        _result = _args;
    };

    case "placementUrban": {
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["placementUrban", _args];
        } else { _args = _logic getVariable ["placementUrban", DEFAULT_PLACEMENT_URBAN]; };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["placementUrban", _args];
        };
        _result = _args;
    };

    case "placementRural": {
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["placementRural", _args];
        } else { _args = _logic getVariable ["placementRural", DEFAULT_PLACEMENT_RURAL]; };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["placementRural", _args];
        };
        _result = _args;
    };

    case "virtualAttrition": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["virtualAttrition", _args];
        } else { _args = _logic getVariable ["virtualAttrition", DEFAULT_VIRTUAL_ATTRITION]; };
        if (typeName _args == "STRING") then {
            _args = (_args in ["1","true"]);
            _logic setVariable ["virtualAttrition", _args];
        };
        if (typeName _args == "SCALAR") then {
            _args = _args > 0;
            _logic setVariable ["virtualAttrition", _args];
        };
        _result = _args;
    };

}; // switch

TRACE_1("minefields - output",_result);
_result
