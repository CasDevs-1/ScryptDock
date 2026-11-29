import tkinter as tk
from tkinter import filedialog, messagebox
import os
import sys

# Configure VLC native libraries before importing python-vlc
vlc_dir = os.environ.get("VLC_DIR")

if vlc_dir and os.path.isfile(os.path.join(vlc_dir, "libvlc.dll")):
    os.add_dll_directory(vlc_dir)
    os.environ["PYTHON_VLC_LIB_PATH"] = os.path.join(vlc_dir, "libvlc.dll")
    os.environ["PYTHON_VLC_MODULE_PATH"] = os.path.join(vlc_dir, "plugins")

import vlc