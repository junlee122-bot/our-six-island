"""게임 사본(저장소가 아니라 내려받은 폴더)을 맥 대조판으로 바꾼다. 게임 브랜치는 고치지 않는다.
  name  안쪽 이름(실행 파일, 꾸러미)만 영문. 보이는 이름, 저장 자리, 앱 식별자는 그대로
  probe 계측용: 화질 첫 값, SDFGI, 입체 안개를 환경 변수로 고르고, 걸어 보는 시험을 함께 넣는다. 전달하지 않는다"""
import shutil, sys, pathlib
root, what = pathlib.Path(sys.argv[1]), sys.argv[2:]
def change(f, a, b, many=1):
    p = root / f; s = p.read_text(); assert s.count(a) == many, (f, a, s.count(a)); p.write_text(s.replace(a, b))
if "name" in what:
    # build.mjs가 맥 판을 만들 때만 적는다. 저장 자리는 이름에서 나오므로, 정해 둔 자리가 없는 판에는 지금까지의 자리를 적어 준다
    change("../godot-forge/release/build.mjs", "  if (mac) { // the Mac asks", """  if (mac) writeFileSync(p, readFileSync(p, 'utf8').replace(at, `${at}config/name.macos="MoshiIsland"\\n${SAVES[isle] ? '' : 'config/use_custom_user_dir.macos=true\\nconfig/custom_user_dir_name.macos="Godot/app_userdata/범타듀밸리2"\\n'}`));
  if (mac) { // the Mac asks""")
    change("boot/boot.gd", "func _ready() -> void:\n", 'func _ready() -> void:\n\tget_window().title = "범타듀밸리2"\n')
if "probe" in what:
    change("atmosphere.gd", "\tset_quality(0)\n", '\tset_quality(int(OS.get_environment("MAC_Q")))\n')
    change("main.gd", "\tquality(0)\n", '\tquality(int(OS.get_environment("MAC_Q")))\n')
    change("atmosphere.gd", "env.sdfgi_enabled = q == 0", 'env.sdfgi_enabled = q == 0 and OS.get_environment("MAC_SDFGI") != "off" and atoms()')
    change("atmosphere.gd", "env.volumetric_fog_enabled = q < 2", 'env.volumetric_fog_enabled = q < 2 and OS.get_environment("MAC_FOG") != "off" and atoms()')
    # 게임에 권할 고침: 두 효과가 쓰는 그림을 이 그래픽 장치가 못 만들면 그 둘만 뺀다. MAC_CHECK=on일 때만 켜서 앞뒤를 견준다
    with open(root / "atmosphere.gd", "a") as f:
        f.write("""
static func can() -> bool:
	var d := RenderingServer.get_rendering_device()
	return d == null or d.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R32_UINT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_ATOMIC_BIT)
static func atoms() -> bool:
	return OS.get_environment("MAC_CHECK") != "on" or can()
""")
    shutil.copy(pathlib.Path(__file__).with_name("mac_walk.gd"), root / "mac_walk.gd")
