"""게임 사본에 걸어 보는 시험(mac_walk.gd) 하나만 더한다. 게임의 코드는 바꾸지 않는다: 화질도 고침도 게임에 들어 있는 그대로다. 이 사본은 전달하지 않는다."""
import pathlib, shutil, sys
shutil.copy(pathlib.Path(__file__).with_name("mac_walk.gd"), pathlib.Path(sys.argv[1]) / "mac_walk.gd")
