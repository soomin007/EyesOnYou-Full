"""Godot 을 사용자 화면에 띄우지 않고 실행한다.

    python tools/hidden_desktop.py [--timeout 120] [--env KEY=VALUE ...] -- <godot 인자...>
    예) python tools/hidden_desktop.py --env SHOT_OUT=C:/tmp/a -- --path . --fixed-fps 60 --disable-vsync tools/map_shots.tscn

왜 필요한가: 헤드리스로 띄우면 Godot 은 그림을 그리지 않는다. 그림이 필요하면 진짜 창이 있어야 하는데, 창을 화면 밖
좌표에 두는 방법(--position -4000,-4000)은 통하지 않는다. Godot 이 창 좌표를 보이는 화면 범위로 끌어온다. 그래서 창이
사용자가 하던 일 위에 뜨고 초점까지 빼앗는다(2026-12-22 사용자 지적).
여기서는 윈도우의 별도 데스크톱(Win32 desktop)을 만들어 그 위에서 실행한다. GPU 는 그대로 쓰고, 사용자 화면에는
아무것도 나타나지 않는다. 윈도우가 아니면 평소처럼 실행한다.

게임 패드는 데스크톱이나 초점과 상관없이 모든 프로그램에 전달된다. 사용자가 패드로 다른 게임을 하면 그 입력이 여기
들어와 컷씬이 넘어가고 조작 안내가 패드 표기로 바뀐다. 거꾸로 여기서 패드를 진동시킬 수도 있다. 그래서 패드를 아예
못 보게 막는다(PAD_OFF).

사용자가 컴퓨터를 쓰는 중일 수 있으므로 우선순위를 낮추고, 동시에 도는 수를 컴퓨터 전체에서 제한한다
(창모드 3개, 헤드리스 7개 · 여러 작업 폴더에서 동시에 불러도 합쳐서 이 수를 넘지 않는다).

사진과 필름과 굽기는 파일을 많이 남긴다. 쌓인 것이 147GB가 되어 사용자의 드라이브가 거의 찬 적이 있다(2026-12-28).
그래서 그림을 그리는 실행은 시작하기 전에 남은 자리를 재고, 모자라면 알리거나 멈춘다(ROOMY, TIGHT).
"""

import ctypes
import os
import shutil
import subprocess
import sys
import tempfile
import time
from contextlib import contextmanager
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ROOMY, TIGHT = 80.0, 40.0      # 드라이브에 남은 자리(GB). 앞의 수보다 적으면 알리고, 뒤의 수보다 적으면 그림을 그리는 실행을 하지 않는다


def _find_godot() -> str:
    """환경 변수 GODOT, 없으면 저장소 위쪽 폴더들에서 Godot 4.8 콘솔 실행 파일을 찾는다."""
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    for up in ROOT.parents:
        found = sorted(up.glob("Godot_v4.8*console.exe"))
        if found:
            return str(found[-1])
    return "godot"


GODOT = _find_godot()
WINDOWED_SLOTS = 3
HEADLESS_SLOTS = int(os.environ.get("EOY_SLOTS", "7"))      # 사용자가 컴퓨터를 쓰지 않는다고 했을 때만 EOY_SLOTS=14 처럼 늘린다
IS_WIN = sys.platform == "win32"
# 있을 수 없는 장치 번호만 허용해 연결된 패드를 전부 무시하게 한다(Godot 은 SDL 로 패드를 읽는다).
PAD_OFF = {"SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT": "0x0001/0x0001"}
BELOW_NORMAL = 0x4000
NO_WINDOW = 0x08000000

if IS_WIN:
    import msvcrt
    from ctypes import wintypes as W

    _k32 = ctypes.WinDLL("kernel32", use_last_error=True)
    _u32 = ctypes.WinDLL("user32", use_last_error=True)

    class _StartupInfo(ctypes.Structure):
        _fields_ = [
            ("cb", W.DWORD), ("lpReserved", W.LPWSTR), ("lpDesktop", W.LPWSTR), ("lpTitle", W.LPWSTR),
            ("dwX", W.DWORD), ("dwY", W.DWORD), ("dwXSize", W.DWORD), ("dwYSize", W.DWORD),
            ("dwXCountChars", W.DWORD), ("dwYCountChars", W.DWORD), ("dwFillAttribute", W.DWORD),
            ("dwFlags", W.DWORD), ("wShowWindow", W.WORD), ("cbReserved2", W.WORD), ("lpReserved2", ctypes.c_void_p),
            ("hStdInput", W.HANDLE), ("hStdOutput", W.HANDLE), ("hStdError", W.HANDLE),
        ]

    class _ProcessInfo(ctypes.Structure):
        _fields_ = [("hProcess", W.HANDLE), ("hThread", W.HANDLE), ("dwProcessId", W.DWORD), ("dwThreadId", W.DWORD)]

    _u32.CreateDesktopW.argtypes = [W.LPCWSTR, W.LPCWSTR, ctypes.c_void_p, W.DWORD, W.DWORD, ctypes.c_void_p]
    _u32.CreateDesktopW.restype = W.HANDLE
    _k32.CreateProcessW.argtypes = [
        W.LPCWSTR, W.LPWSTR, ctypes.c_void_p, ctypes.c_void_p, W.BOOL, W.DWORD, ctypes.c_void_p, W.LPCWSTR,
        ctypes.POINTER(_StartupInfo), ctypes.POINTER(_ProcessInfo),
    ]
    _k32.CreateProcessW.restype = W.BOOL
    _k32.WaitForSingleObject.argtypes = [W.HANDLE, W.DWORD]
    _k32.WaitForSingleObject.restype = W.DWORD
    _k32.GetExitCodeProcess.argtypes = [W.HANDLE, ctypes.POINTER(W.DWORD)]
    _k32.TerminateProcess.argtypes = [W.HANDLE, W.UINT]
    _k32.CloseHandle.argtypes = [W.HANDLE]
    _k32.SetHandleInformation.argtypes = [W.HANDLE, W.DWORD, W.DWORD]
    _k32.CreateMutexW.argtypes = [ctypes.c_void_p, W.BOOL, W.LPCWSTR]
    _k32.CreateMutexW.restype = W.HANDLE
    _k32.ReleaseMutex.argtypes = [W.HANDLE]
    _k32.WaitForMultipleObjects.argtypes = [W.DWORD, ctypes.POINTER(W.HANDLE), W.BOOL, W.DWORD]
    _k32.WaitForMultipleObjects.restype = W.DWORD
    _k32.CreateJobObjectW.argtypes = [ctypes.c_void_p, W.LPCWSTR]
    _k32.CreateJobObjectW.restype = W.HANDLE
    _k32.SetInformationJobObject.argtypes = [W.HANDLE, ctypes.c_int, ctypes.c_void_p, W.DWORD]
    _k32.AssignProcessToJobObject.argtypes = [W.HANDLE, W.HANDLE]
    _k32.TerminateJobObject.argtypes = [W.HANDLE, W.UINT]

    class _JobLimit(ctypes.Structure):   # JOBOBJECT_EXTENDED_LIMIT_INFORMATION
        _fields_ = [
            ("PerProcessTime", ctypes.c_int64), ("PerJobTime", ctypes.c_int64), ("LimitFlags", W.DWORD),
            ("MinSet", ctypes.c_size_t), ("MaxSet", ctypes.c_size_t), ("ActiveLimit", W.DWORD),
            ("Affinity", ctypes.c_size_t), ("Priority", W.DWORD), ("Scheduling", W.DWORD),
            ("Io", ctypes.c_uint64 * 6), ("Memory", ctypes.c_size_t * 4),
        ]

_DESKTOP = "eoy_capture"
_desktop_handle = None   # 핸들을 쥐고 있어야 데스크톱이 사라지지 않는다


@contextmanager
def _slot(kind: str, count: int):
    """컴퓨터 전체에서 동시에 도는 Godot 수를 제한한다. 자리가 안 나면 3분 뒤에는 그냥 진행한다.

    자리마다 뮤텍스 하나다. 세마포어로 세면 쥐고 있던 프로그램이 강제로 끝났을 때 자리가 돌아오지 않는다
    (2026-12-23 에 일곱 자리 가운데 넷이 새어 나가 모든 검사가 3분씩 기다렸다). 뮤텍스는 윈도우가 돌려준다."""
    if not IS_WIN:
        yield
        return
    seats = (W.HANDLE * count)(*[_k32.CreateMutexW(None, False, f"Local\\eoy_{kind}_seat_{i}") for i in reversed(range(count))])      # 자리를 늘린 쪽이 늘어난 자리부터 쓴다
    r = _k32.WaitForMultipleObjects(count, seats, False, 180_000)
    mine = r & 0x7F if r < 0x80 + count and (r & 0x7F) < count else -1     # 0x80 부터는 주인이 죽어 돌아온 자리
    try:
        yield
    finally:
        if mine >= 0:
            _k32.ReleaseMutex(seats[mine])
        for h in seats:
            _k32.CloseHandle(h)


class _Tree:
    """실행 하나의 프로세스 묶음. Godot 콘솔판은 본체를 자식으로 띄우므로 묶음째 끝내야 한다.
    이 파이썬이 강제로 끝나도 묶음이 닫히면서 함께 끝난다."""

    def __init__(self) -> None:
        self.h = None
        if IS_WIN:
            self.h = _k32.CreateJobObjectW(None, None)
            lim = _JobLimit()
            # KILL_ON_JOB_CLOSE 와 PRIORITY_CLASS. Godot 는 켜지자마자 제 우선순위를 보통보다 위로 올린다. 묶음에 못 박아 두지 않으면
            # 사용자가 하던 게임이 시험에 밀려 끊긴다(2026-12-26).
            lim.LimitFlags = 0x2000 | 0x20
            lim.Priority = BELOW_NORMAL
            _k32.SetInformationJobObject(self.h, 9, ctypes.byref(lim), ctypes.sizeof(lim))

    def add(self, process: int) -> None:
        if self.h:
            _k32.AssignProcessToJobObject(self.h, process)

    def kill(self) -> None:
        if self.h:
            _k32.TerminateJobObject(self.h, 1)

    def __enter__(self) -> "_Tree":
        return self

    def __exit__(self, *_: object) -> None:
        if self.h:
            _k32.CloseHandle(self.h)
            self.h = None


def run_headless(args: list[str], env: dict, timeout: float) -> tuple[int, str]:
    """헤드리스 실행. 우선순위를 낮추고 콘솔 창도 만들지 않는다."""
    cmd = [GODOT, "--headless"] + args
    env = {**env, "EOY_TEST": "1"}
    with _slot("headless", HEADLESS_SLOTS), _Tree() as tree:
        p = subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, encoding="utf-8",
                             errors="replace", creationflags=(BELOW_NORMAL | NO_WINDOW) if IS_WIN else 0)
        if IS_WIN:
            tree.add(int(p._handle))
        try:
            out, err = p.communicate(timeout=timeout)
        except subprocess.TimeoutExpired as late:
            tree.kill()
            p.kill()
            late.output, late.stderr = p.communicate()      # 멈춘 데까지의 기록을 부른 쪽이 볼 수 있게 한다
            raise
    return p.returncode, out + err


def _keep_room() -> None:
    """사용자의 드라이브를 시험 파일로 채우지 않는다."""
    left = shutil.disk_usage(ROOT.anchor).free / 2 ** 30
    if left < TIGHT:
        raise SystemExit(f"[hidden] {ROOT.anchor} 에 {left:.0f}GB만 남아 멈춘다. 다 쓴 사진과 필름과 굽기의 날것부터 지운다")
    if left < ROOMY:
        print(f"[hidden] {ROOT.anchor} 에 {left:.0f}GB가 남았다. 다 쓴 사진과 필름을 지울 때다", file=sys.stderr)


def run_hidden(args: list[str], env: dict, timeout: float) -> tuple[int, str]:
    """그림이 필요한 실행. 창은 별도 데스크톱에만 생긴다. 시간을 넘기면 subprocess.TimeoutExpired."""
    cmd = [GODOT] + args
    _keep_room()
    env = {**env, **PAD_OFF, "EOY_TEST": "1"}      # EOY_TEST: 게임이 바깥 브라우저를 열지 않는다(GameState.open_page)
    with _slot("windowed", WINDOWED_SLOTS):
        if not IS_WIN:
            p = subprocess.run(cmd, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
            return p.returncode, p.stdout + p.stderr
        return _run_on_desktop(cmd, env, timeout)


def _run_on_desktop(cmd: list[str], env: dict, timeout: float) -> tuple[int, str]:
    global _desktop_handle
    if _desktop_handle is None:
        # 여러 실행이 같은 순간에 시작하면 드물게 접근 거부(5)가 난다. 잠깐 쉬었다 다시 연다.
        for attempt in range(12):
            _desktop_handle = _u32.CreateDesktopW(_DESKTOP, None, None, 0, 0x10000000, None)
            if _desktop_handle:
                break
            error = ctypes.get_last_error()
            time.sleep(0.15 + 0.1 * attempt)
        else:
            _desktop_handle = None
            raise ctypes.WinError(error)
    si = _StartupInfo()
    si.cb = ctypes.sizeof(si)
    si.lpDesktop = "WinSta0\\" + _DESKTOP
    si.dwFlags = 0x100   # STARTF_USESTDHANDLES
    with tempfile.TemporaryFile() as out, open(os.devnull, "rb") as nul, _Tree() as tree:
        h_out, h_nul = msvcrt.get_osfhandle(out.fileno()), msvcrt.get_osfhandle(nul.fileno())
        for h in (h_out, h_nul):
            _k32.SetHandleInformation(h, 1, 1)
        si.hStdInput, si.hStdOutput, si.hStdError = h_nul, h_out, h_out
        block = "\0".join(f"{k}={v}" for k, v in sorted(env.items(), key=lambda t: t[0].upper())) + "\0\0"
        pi = _ProcessInfo()
        flags = 0x400 | NO_WINDOW | BELOW_NORMAL   # 0x400 = 환경 블록이 유니코드
        if not _k32.CreateProcessW(None, ctypes.create_unicode_buffer(subprocess.list2cmdline(cmd)), None, None, True, flags,
                                   ctypes.create_unicode_buffer(block), None, ctypes.byref(si), ctypes.byref(pi)):
            raise ctypes.WinError(ctypes.get_last_error())
        tree.add(pi.hProcess)
        try:
            if _k32.WaitForSingleObject(pi.hProcess, int(timeout * 1000)) != 0:
                tree.kill()
                raise subprocess.TimeoutExpired(cmd, timeout)
            code = W.DWORD()
            _k32.GetExitCodeProcess(pi.hProcess, ctypes.byref(code))
        finally:
            _k32.CloseHandle(pi.hThread)
            _k32.CloseHandle(pi.hProcess)
        out.seek(0)
        return code.value, out.read().decode("utf-8", "replace")


def fresh(folder: Path, kinds: tuple[str, ...] = ("*.png",)) -> Path:
    """사진을 담을 폴더를 만들고, 전에 찍은 것을 비운다. 저장소의 그림이 든 폴더는 비우지 않고 멈춘다."""
    out = Path(folder).resolve()
    if out == ROOT or (ROOT in out.parents and ROOT / "build" not in [out, *out.parents]):
        raise SystemExit(f"[멈춤] {out} 는 저장소 안의 폴더다. 사진은 저장소 밖이나 build/ 아래에 담는다")
    out.mkdir(parents=True, exist_ok=True)
    for kind in kinds:
        for f in out.glob(kind):
            f.unlink()
    return out


def isolated_env(folder: Path, extra: dict | None = None) -> dict:
    """APPDATA 를 바꿔 user:// 를 나눈다. 실제 세이브를 건드리지 않고 동시에 돌려도 섞이지 않는다."""
    folder.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env["APPDATA"] = str(folder)
    env["EOY_TEST"] = "1"
    env.update(extra or {})
    return env


def main() -> int:
    argv = sys.argv[1:]
    if "--" not in argv:
        print(__doc__)
        return 2
    cut = argv.index("--")
    head, args = argv[:cut], argv[cut + 1:]
    timeout, extra = 120.0, {}
    i = 0
    while i < len(head):
        if head[i] == "--timeout":
            timeout = float(head[i + 1])
        elif head[i] == "--env":
            k, _, v = head[i + 1].partition("=")
            extra[k] = v
        i += 2
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="hidden_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td) / "ud", extra)
        if "APPDATA" in extra:
            env["APPDATA"] = extra["APPDATA"]
        try:
            rc, log = (run_headless([a for a in args if a != "--headless"], env, timeout) if "--headless" in args
                       else run_hidden(args, env, timeout))
        except subprocess.TimeoutExpired as late:
            print(f"{late.output or ''}{late.stderr or ''}\n[hidden] {timeout:.0f}초를 넘겨 멈췄다")
            return 124
    print(log)
    print(f"[hidden] rc={rc} {time.time() - t0:.1f}초")
    return rc


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
