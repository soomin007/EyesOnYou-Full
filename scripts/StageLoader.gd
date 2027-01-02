class_name StageLoader
extends Node

# 스테이지가 쓰는 스크립트를 타이틀과 브리핑이 떠 있는 동안 하나씩 읽어 둔다.
# 한 번에 읽으면 첫 스테이지에 들어서는 순간 멈춘다(웹에서 PC 1.2초, 폰은 그 몇 배).
# 두 프레임에 하나씩만 읽고, 방금 무언가를 눌렀으면 잠깐 쉰다. 스테이지가 먼저 뜨면 남은 것은 그때 한꺼번에 읽힌다.

const REST_AFTER_INPUT: float = 0.3

# tools/load_order.py 가 적는다. 손으로 고치지 않는다.
const ORDER: Array = [
	"scripts/GroundShadow.gd",
	"scripts/maps/MapsElectrical.gd",
	"scripts/gfx/RoomList.gd",
	"scripts/maps/MapsFacility.gd",
	"scripts/maps/MapsGarage.gd",
	"scripts/maps/MapsHazard.gd",
	"scripts/maps/MapsOutskirts.gd",
	"scripts/maps/MapsTrial.gd",
	"scripts/maps/MapsWarehouse.gd",
	"scripts/maps/MapsWater.gd",
	"scripts/maps/MapsEscape.gd",
	"scripts/SkillTreeData.gd",
	"scripts/SkillIcon.gd",
	"scripts/state/Loc.gd",
	"scripts/TextUtil.gd",
	"scripts/gfx/MeshPainter.gd",
	"scripts/ui/LightBox.gd",
	"scripts/gfx/BackdropProps.gd",
	"scripts/gfx/BakedDevices.gd",
	"scripts/gfx/RoomLightMap.gd",
	"scripts/gfx/RoomLight.gd",
	"scripts/RouteData.gd",
	"scripts/gfx/ActorPainter.gd",
	"scripts/gfx/BakedParts.gd",
	"scripts/gfx/BakedPainter.gd",
	"scripts/gfx/FxRecipes.gd",
	"scripts/gfx/FxLight.gd",
	"scripts/gfx/RoomCtx.gd",
	"scripts/stage/Flight.gd",
	"scripts/gfx/BakedMachines.gd",
	"scripts/arms/Arms.gd",
	"scripts/state/Difficulty.gd",
	"scripts/night/NightRules.gd",
	"scripts/ui/VeilFace.gd",
	"scripts/gfx/actors/AgentRig.gd",
	"scripts/DestructibleCover.gd",
	"scripts/EndingResolver.gd",
	"scripts/VeilDialogue.gd",
	"scripts/enemy/LandingMark.gd",
	"scripts/gfx/RopeArt.gd",
	"scripts/FirePatch.gd",
	"scripts/Bomb.gd",
	"scripts/enemy/PatrolBehavior.gd",
	"scripts/ui/HeartRow.gd",
	"scripts/ui/SkillScene.gd",
	"scripts/gfx/MachineProps.gd",
	"scripts/gfx/SkyKit.gd",
	"scripts/gfx/TerrainSkin.gd",
	"scripts/ui/UiInk.gd",
	"scripts/ui/TitleArt.gd",
	"scripts/ui/PadMark.gd",
	"scripts/ui/UiHint.gd",
	"scripts/SkillTreeOverlay.gd",
	"scripts/ui/VisorPane.gd",
	"scripts/LevelUpOverlay.gd",
	"scripts/ui/PlaceCard.gd",
	"scripts/ui/WaitCover.gd",
	"scripts/ui/LevelList.gd",
	"scripts/ui/PausePage.gd",
	"scripts/Grenade.gd",
	"scripts/night/NightBomber.gd",
	"scripts/night/NightLamp.gd",
	"scripts/night/NightBlasts.gd",
	"scripts/gfx/SignalRun.gd",
	"scripts/WebMusic.gd",
	"scripts/night/NightCues.gd",
	"scripts/ElectricArc.gd",
	"scripts/gfx/BakedProp.gd",
	"scripts/SweepBeam.gd",
	"scripts/VeilSight.gd",
	"scripts/ui/HealShardPips.gd",
	"scripts/stage/ExitSteps.gd",
	"scripts/PlaygroundOverlay.gd",
	"scripts/TouchControls.gd",
	"scripts/BossMissile.gd",
	"scripts/FallingDebris.gd",
	"scripts/BossSentinel.gd",
	"scripts/boss/SentinelEye.gd",
	"scripts/boss/SentinelLeash.gd",
	"scripts/boss/SentinelDirector.gd",
	"scripts/gfx/rooms/Cooling.gd",
	"scripts/gfx/rooms/Relay.gd",
	"scripts/gfx/rooms/Hauling.gd",
	"scripts/gfx/rooms/Cargo.gd",
	"scripts/gfx/rooms/Escapes.gd",
	"scripts/gfx/rooms/CoreRooms.gd",
	"scripts/gfx/rooms/Grounds.gd",
	"scripts/gfx/rooms/Outskirts.gd",
	"scripts/gfx/rooms/Power.gd",
	"scripts/gfx/rooms/LastLine.gd",
	"scripts/gfx/rooms/Sealed.gd",
	"scripts/gfx/rooms/Security.gd",
	"scripts/gfx/rooms/Vaults.gd",
	"scripts/gfx/rooms/Underground.gd",
	"scripts/gfx/TexSample.gd",
	"scripts/state/StageMetrics.gd",
	"scripts/ui/SayPace.gd",
	"scripts/ui/TalkLine.gd",
	"scripts/CondensateDrip.gd",
	"scripts/CycleShutter.gd",
	"scripts/DefenseCore.gd",
	"scripts/DischargeJet.gd",
	"scripts/Searchlight.gd",
	"scripts/TrainHazard.gd",
	"scripts/WindGust.gd",
	"scripts/HealShard.gd",
	"scripts/ExpOrb.gd",
	"scripts/cut/CutWire.gd",
	"scripts/EnemyIcon.gd",
	"scripts/stage/RecordGhost.gd",
	"scripts/ArcturusDocumentOverlay.gd",
	"scripts/LeverInteractable.gd",
	"scripts/BulletTrap.gd",
	"scripts/LaserTripwire.gd",
	"scripts/StoryDialogue.gd",
	"scripts/ui/TalkBox.gd",
	"scripts/DisguisedSpike.gd",
	"scripts/SteamVent.gd",
	"scripts/Interference.gd",
	"scripts/stage/StageNight.gd",
	"scripts/stage/TrialHall.gd",
	"scripts/cut/CutCable.gd",
	"scripts/cut/CutPipes.gd",
	"scripts/cut/CutDrip.gd",
	"scripts/cut/CutGun.gd",
	"scripts/cut/CutLamps.gd",
	"scripts/cut/CutLight.gd",
	"scripts/cut/CutMark.gd",
	"scripts/cut/CutScan.gd",
	"scripts/cut/CutSound.gd",
	"scripts/cut/CutArc.gd",
	"scripts/cut/CutSpark.gd",
	"scripts/cut/CutSteam.gd",
	"scripts/cut/CutLoad.gd",
	"scripts/cut/CutWeight.gd",
	"scripts/cut/CutRoom.gd",
	"scripts/cut/CaveIn.gd",
	"scripts/cut/CutTrain.gd",
	"scripts/cut/CutBeam.gd",
	"scripts/cut/CutGate.gd",
	"scripts/cut/CutGloom.gd",
	"scripts/cut/CutRelay.gd",
	"scripts/cut/CutLine.gd",
	"scripts/cut/CutDock.gd",
	"scripts/cut/CutProp.gd",
	"scripts/cut/CutMine.gd",
	"scripts/arms/HeldArm.gd",
]

static var _begun: bool = false
static var _kept: Array = []        # 놓으면 다시 읽어야 한다

var _i: int = -1                   # 첫 조각은 말하는 글꼴이다. 첫 대사가 브리핑에서 바로 나온다
var _rest: float = 0.0
var _skip: bool = false

static func begin(tree: SceneTree) -> void:
	if _begun:
		return
	_begun = true
	var n := StageLoader.new()
	n.name = "StageLoader"
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(n)

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton:
		_rest = REST_AFTER_INPUT

func _process(delta: float) -> void:
	_rest -= delta
	_skip = not _skip
	if _skip or _rest > 0.0:
		return
	if _i >= ORDER.size():
		if Shroud.ahead():                # 옛 VEIL 의 두건
			return
		_keep("res://scenes/stage.tscn")
		queue_free()
		return
	if _i < 0:
		Loc.voice(true)
	else:
		_keep("res://" + str(ORDER[_i]))
	_i += 1

static func _keep(path: String) -> void:
	if ResourceLoader.exists(path):
		_kept.append(load(path))
