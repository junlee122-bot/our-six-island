# 맥 시험과 게임에 권하는 고침

GitHub의 가상 맥에서만 돈다. 이 폴더나 `.github/workflows/mac-try.yml`을 `claude/dazzling-volta-yqxca8`에 올리면 시작한다. 게임 브랜치는 고치지 않고, 내려받은 사본만 `variant.py`로 바꾼다. 실물 맥은 아직 본 적이 없다.

- `sign.sh`: 손대지 않은 앱의 서명을 본다. 온전할 때만 애플 판정을 따로 적는다.
- `play.sh`, `mac_walk.gd`: 계측용 사본으로 정해 둔 순서를 두 번 논다. 이 앱은 아무에게도 주지 않는다.

시험한 게임은 `dd6a37f`이다. 아래 둘은 아직 게임에 넣지 않았다.

## 1. 앱 안쪽 이름을 영문으로

실행 파일과 꾸러미 이름이 한글이면 맥에서 압축을 풀자마자 `a sealed resource is missing or invalid`가 난다. 맥에서 다시 서명해도 같다. 안쪽 이름만 영문이면 압축 푸는 세 방법과 두 종류의 맥에서 모두 온전하고, 겉 폴더 이름은 한글이어도 괜찮다.

- `godot-forge/release/build.mjs`: 맥 판을 만들 때 `project.godot`에 `config/name.macos="MoshiIsland"`를 적는다. 저장 자리는 이름에서 나오므로, 정해 둔 자리가 없는 판에는 `config/use_custom_user_dir.macos=true`와 `config/custom_user_dir_name.macos="Godot/app_userdata/범타듀밸리2"`도 적는다. 정확한 줄은 `variant.py`의 `name`에 있다.
- `godot/boot/boot.gd`: `_ready()` 첫 줄에 `get_window().title = "범타듀밸리2"`.
- Finder와 메뉴에 한글 이름을 보이려면 맥에서 `Info.plist`의 `CFBundleName`, `CFBundleDisplayName`을 바꾸고 안쪽부터 다시 서명한 뒤 묶는다(`sign.sh`의 made). 리눅스에서 만든 그대로면 거기에는 MoshiIsland로 보인다.
- 앱 식별자와 저장 자리는 그대로인 것을 봤다. 패치가 새 꾸러미 이름에서도 되는지는 아직 안 봤다.

## 2. 장치가 못 하는 두 효과만 빼기

가상 애플 칩 맥은 `R32_UINT`의 atomic 그림을 못 만든다. SDFGI와 입체 안개가 각각 그것을 써서, 하나만 켜도 신호 11로 꺼진다. `godot/atmosphere.gd`의 `set_quality`에서 켤 때 물어보면 된다. 지원하는 장치에서는 아무것도 바뀌지 않는다.

```gdscript
static func can() -> bool:
	var d := RenderingServer.get_rendering_device()
	return d == null or d.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R32_UINT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_ATOMIC_BIT)

env.sdfgi_enabled = q == 0 and can()
env.volumetric_fog_enabled = q < 2 and can()
```

## 남은 것

- 가상 인텔 맥은 창이 뜨기 전에 `newIndirectArgumentEncoderWithLayout`에서 신호 6으로 꺼진다. 화질과 상관없다. 원인은 모른다.
- 실물 맥의 기본 그리기, 소리, 한글 입력, 조작. 윈도우와 함께 하기, 패치. 애플 서명과 공증.
