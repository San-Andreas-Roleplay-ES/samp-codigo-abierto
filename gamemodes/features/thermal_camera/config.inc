#if !defined THERMAL_STANDALONE_EQUIPMENT
    #define THERMAL_STANDALONE_EQUIPMENT 1
#endif

#define THERMAL_MODEL_ID             (-21110)
#define THERMAL_BASE_MODEL           (19300)
#define THERMAL_DFF                  "thermal_camera/camera.dff"
#define THERMAL_TXD                  "thermal_camera/camera.txd"
#define THERMAL_DFF_CRC              (0xD583EFA3)
#define THERMAL_TXD_CRC              (0x42EE3A3E)
#define THERMAL_RIGHT_HAND           (6)
#define THERMAL_LEFT_HAND            (5)
#define THERMAL_NO_SLOT              (-1)
#define THERMAL_POSE_LIB             "CAMERA"
#define THERMAL_POSE_NAME            "picstnd_in"
#define THERMAL_POSE_SPEED           (4.1)
#define THERMAL_POSE_RETRY_MS        (600)
#define THERMAL_TICK_MS              (250)
#define THERMAL_PAIR_TIMEOUT_MS      (5000)
#define THERMAL_LINK_TIMEOUT_MS      (6500)
#define THERMAL_ANCHOR_TOLERANCE     (0.8)
#define THERMAL_MESSAGE_COLOUR       (0xDADADAFF)
#define THERMAL_WIRE_PREFIX          "THERMAL_CAMERA/1/"
#define THERMAL_LEGACY_WIRE_PREFIX   "LSFD/TIC/1/"
#define THERMAL_LEGACY_RETRY_MS      (2000)
#define THERMAL_SIGNAL_SIZE          (48)
#define THERMAL_MAX_TICKET           (999999999)

new const Float:ThermalHandOffset[] = {0.150, 0.075, -0.015};
new const Float:ThermalHandRotation[] = {180.0, -90.0, 0.0};

enum E_THERMAL_PHASE
{
    THERMAL_IDLE,
    THERMAL_PAIRING,
    THERMAL_VIEWING
}

enum E_THERMAL_PLAYER
{
    E_THERMAL_PHASE:ThermalPhase,
    PlayerText:ThermalSignal,
    ThermalTicket,
    ThermalLastReply,
    ThermalInterior,
    ThermalWorld,
    Float:ThermalAnchorX,
    Float:ThermalAnchorY,
    Float:ThermalAnchorZ,
    ThermalBeforePose,
    ThermalPoseAt,
    bool:ThermalRetryPose,
    bool:ThermalLegacySignal,
    bool:ThermalHostLocked,
    bool:ThermalAssetsReady,
    ThermalHeldSlots,
    ThermalIssuedSlot
}

new ThermalPlayer[MAX_PLAYERS][E_THERMAL_PLAYER];
new bool:ThermalModelReady;
new ThermalLastTicket;
new ThermalTimer;
