class cfgFunctions {
    class PREFIX {
        class COMPONENT {
            class minefields {
                description = "Dynamic Minefield System - main class";
                file = "\x\alive\addons\mil_minefields\fnc_minefields.sqf";
                RECOMPILE;
            };
            class minefieldsInit {
                description = "Dynamic Minefield System - module init";
                file = "\x\alive\addons\mil_minefields\fnc_minefieldsInit.sqf";
                RECOMPILE;
            };
            class minefieldsSaveData {
                description = "Save minefield state to DB";
                file = "\x\alive\addons\mil_minefields\fnc_minefieldsSaveData.sqf";
                RECOMPILE;
            };
            class minefieldsLoadData {
                description = "Load minefield state from DB";
                file = "\x\alive\addons\mil_minefields\fnc_minefieldsLoadData.sqf";
                RECOMPILE;
            };
        };
    };
};
