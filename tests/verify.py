"""Run the Amberwild mock-engine integration suite from any working directory."""
import ctypes as C
import ctypes.util
import os
from pathlib import Path

root = Path(__file__).resolve().parent
lib = C.CDLL(ctypes.util.find_library("luajit-5.1") or "libluajit-5.1.so")
lib.luaL_newstate.restype = C.c_void_p
lib.lua_tolstring.restype = C.c_char_p
tests = [(case, mode) for case in ("integration.lua","habitat.lua") for mode in ("standard","disabled","collision")]
tests += [("care_test.lua","standard"), ("jobs_test.lua","standard")]
tests += [("navigation_test.lua","standard"), ("prey_test.lua","standard")]
tests += [("formation_test.lua","standard")]
tests += [("hunt_test.lua",mode) for mode in ("standard","tameonly","off")]
tests += [("wildlife_test.lua",mode) for mode in ("standard","pack","forced","disabled","off")]
for case, mode in tests:
    state = C.c_void_p(lib.luaL_newstate())
    lib.luaL_openlibs(state)
    os.environ["AW_TEST_MODE"] = mode
    os.environ["AW_TEST_DIR"] = str(root)
    try:
        if lib.luaL_loadfile(state, os.fsencode(root / case)) or lib.lua_pcall(state, 0, 0, 0):
            raise SystemExit(lib.lua_tolstring(state, -1, None).decode())
    finally:
        lib.lua_close(state)
