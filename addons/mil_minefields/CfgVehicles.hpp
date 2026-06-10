class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Edit; class Combo; class ModuleDescription; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; };
        class ModuleDescription;
    };
    class ADDON : ModuleAliveBase
    {
        scope = 2;
        displayName = "$STR_ALIVE_MINEFIELDS";
        function = "ALIVE_fnc_minefieldsInit";
        isGlobal = 2;
        isPersistent = 0;
        author = MODULE_AUTHOR;
        functionPriority = 140;
        icon = "x\alive\addons\mil_minefields\icon_mil_minefields.paa";
        picture = "x\alive\addons\mil_minefields\icon_mil_minefields.paa";
        class Attributes : AttributesBase
        {
            // ---- General --------------------------------------------------------
            class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_minefields_HDR_GENERAL"; displayName = "GENERAL"; };
            class debug : Combo
            {
                property = "ALiVE_mil_minefields_debug"; displayName = "$STR_ALIVE_MINEFIELDS_DEBUG"; tooltip = "$STR_ALIVE_MINEFIELDS_DEBUG_TT"; defaultValue = """0""";
                class Values { class No { name="No"; value=0; default=1; }; class Yes { name="Yes"; value=1; }; };
            };
            class persistence : Combo
            {
                property = "ALiVE_mil_minefields_persistence"; displayName = "$STR_ALIVE_MINEFIELDS_PERSISTENCE"; tooltip = "$STR_ALIVE_MINEFIELDS_PERSISTENCE_TT"; defaultValue = """0""";
                class Values { class No { name="No"; value=0; default=1; }; class Yes { name="Yes"; value=1; }; };
            };
            class taor : Edit { property = "ALiVE_mil_minefields_taor"; displayName = "$STR_ALIVE_MINEFIELDS_TAOR"; tooltip = "$STR_ALIVE_MINEFIELDS_TAOR_TT"; defaultValue = """"""; };
            class blacklist : Edit { property = "ALiVE_mil_minefields_blacklist"; displayName = "$STR_ALIVE_MINEFIELDS_BLACKLIST"; tooltip = "$STR_ALIVE_MINEFIELDS_BLACKLIST_TT"; defaultValue = """"""; };
            // ---- Ownership & Attrition ------------------------------------------
            class HDR_OWNERSHIP : ALiVE_ModuleSubTitle { property = "ALiVE_mil_minefields_HDR_OWNERSHIP"; displayName = "OWNERSHIP & ATTRITION"; };
            class side : Combo
            {
                property = "ALiVE_mil_minefields_side"; displayName = "$STR_ALIVE_MINEFIELDS_SIDE"; tooltip = "$STR_ALIVE_MINEFIELDS_SIDE_TT"; defaultValue = """EAST""";
                class Values { class East { name="EAST (OPFOR)"; value="EAST"; default=1; }; class West { name="WEST (BLUFOR)"; value="WEST"; }; class Guer { name="IND (INDFOR)"; value="GUER"; }; };
            };
            class virtualAttrition : Combo
            {
                property = "ALiVE_mil_minefields_virtualAttrition"; displayName = "$STR_ALIVE_MINEFIELDS_VATTRITION"; tooltip = "$STR_ALIVE_MINEFIELDS_VATTRITION_TT"; defaultValue = """1""";
                class Values { class Yes { name="Yes"; value=1; default=1; }; class No { name="No"; value=0; }; };
            };
            // ---- Field Parameters -----------------------------------------------
            class HDR_FIELDS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_minefields_HDR_FIELDS"; displayName = "FIELD PARAMETERS"; };
            class minefieldCount : Edit { property = "ALiVE_mil_minefields_minefieldCount"; displayName = "$STR_ALIVE_MINEFIELDS_COUNT"; tooltip = "$STR_ALIVE_MINEFIELDS_COUNT_TT"; defaultValue = """10"""; };
            class minefieldRadius : Edit { property = "ALiVE_mil_minefields_minefieldRadius"; displayName = "$STR_ALIVE_MINEFIELDS_RADIUS"; tooltip = "$STR_ALIVE_MINEFIELDS_RADIUS_TT"; defaultValue = """100"""; };
            class mineDensity : Edit { property = "ALiVE_mil_minefields_mineDensity"; displayName = "$STR_ALIVE_MINEFIELDS_DENSITY"; tooltip = "$STR_ALIVE_MINEFIELDS_DENSITY_TT"; defaultValue = """30"""; };
            class mineClasses : Edit { property = "ALiVE_mil_minefields_mineClasses"; displayName = "$STR_ALIVE_MINEFIELDS_CLASSES"; tooltip = "$STR_ALIVE_MINEFIELDS_CLASSES_TT"; defaultValue = """ATMine,APERSMine,APERSBoundingMine"""; };
            // ---- Placement Weights ----------------------------------------------
            class HDR_PLACEMENT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_minefields_HDR_PLACEMENT"; displayName = "PLACEMENT WEIGHTS"; };
            class placementRoads : Edit { property = "ALiVE_mil_minefields_placementRoads"; displayName = "$STR_ALIVE_MINEFIELDS_P_ROADS"; tooltip = "$STR_ALIVE_MINEFIELDS_P_ROADS_TT"; defaultValue = """33"""; };
            class placementUrban : Edit { property = "ALiVE_mil_minefields_placementUrban"; displayName = "$STR_ALIVE_MINEFIELDS_P_URBAN"; tooltip = "$STR_ALIVE_MINEFIELDS_P_URBAN_TT"; defaultValue = """33"""; };
            class placementRural : Edit { property = "ALiVE_mil_minefields_placementRural"; displayName = "$STR_ALIVE_MINEFIELDS_P_RURAL"; tooltip = "$STR_ALIVE_MINEFIELDS_P_RURAL_TT"; defaultValue = """34"""; };
            class ModuleDescription : ModuleDescription {};
        };
        class ModuleDescription
        {
            description[] = {"$STR_ALIVE_MINEFIELDS_COMMENT","","$STR_ALIVE_MINEFIELDS_USAGE"};
            sync[] = {"ALiVE_mil_OPCOM"};
            class ALiVE_mil_OPCOM { description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
        };
    };
};
