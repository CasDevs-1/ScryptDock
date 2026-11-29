
import tkinter as tk
from tkinter import filedialog, messagebox
import vlc
import os
import sys

class TkVideoPlayer:
    def __init__(self, root):
        self.root = root
        self.root.title("Tk Video Player")
        self.root.geometry("900x600")
        self.root.minsize(500, 350)

        self.instance = vlc.Instance()
        self.player = self.instance.media_player_new()

        self.video = tk.Frame(root, bg="black")
        self.video.pack(fill="both", expand=True, padx=8, pady=8)

        self.controls = tk.Frame(root)
        self.controls.pack(fill="x", padx=8, pady=(0, 8))

        self.open_btn = tk.Button(
            self.controls, text="Open", command=self.open_file
        )
        self.open_btn.pack(side="left")

        self.play_btn = tk.Button(
            self.controls, text="Play", command=self.toggle_play
        )
        self.play_btn.pack(side="left", padx=5)

        self.stop_btn = tk.Button(
            self.controls, text="Stop", command=self.stop
        )
        self.stop_btn.pack(side="left")

        self.position = tk.DoubleVar()
        self.seek = tk.Scale(
            self.controls,
            variable=self.position,
            from_=0,
            to=100,
            orient="horizontal",
            showvalue=False,
            command=self.seek_video
        )
        self.seek.pack(side="left", fill="x", expand=True, padx=10)

        self.time_label = tk.Label(self.controls, text="00:00 / 00:00")
        self.time_label.pack(side="right")

        self.current_file = None
        self.seeking = False

        self.video.bind("<Configure>", self.resize_video)
        self.seek.bind("<ButtonPress-1>", self.begin_seek)
        self.seek.bind("<ButtonRelease-1>", self.end_seek)

        self.root.protocol("WM_DELETE_WINDOW", self.close)
        self.root.after(500, self.update_ui)

    def open_file(self):
        path = filedialog.askopenfilename(
            filetypes=[
                ("Video files", "*.mp4 *.mkv *.avi *.mov *.webm"),
                ("All files", "*.*")
            ]
        )

        if not path:
            return

        self.current_file = path
        media = self.instance.media_new(path)
        self.player.set_media(media)
        self.resize_video()
        self.player.play()
        self.play_btn.config(text="Pause")
        self.root.title(f"Tk Video Player - {os.path.basename(path)}")

    def resize_video(self, event=None):
        if sys.platform.startswith("win"):
            self.player.set_hwnd(self.video.winfo_id())
        elif sys.platform.startswith("linux"):
            self.player.set_xwindow(self.video.winfo_id())
        elif sys.platform == "darwin":
            self.player.set_nsobject(self.video.winfo_id())

    def toggle_play(self):
        if not self.current_file:
            self.open_file()
            return

        if self.player.is_playing():
            self.player.pause()
            self.play_btn.config(text="Play")
        else:
            self.player.play()
            self.play_btn.config(text="Pause")

    def stop(self):
        self.player.stop()
        self.play_btn.config(text="Play")
        self.position.set(0)

    def begin_seek(self, event):
        self.seeking = True

    def end_seek(self, event):
        self.seeking = False
        self.seek_video(self.position.get())

    def seek_video(self, value):
        if self.seeking and self.player.get_length() > 0:
            self.player.set_position(float(value) / 100)

    def format_time(self, milliseconds):
        seconds = max(0, milliseconds // 1000)
        return f"{seconds // 60:02}:{seconds % 60:02}"

    def update_ui(self):
        if self.current_file:
            length = self.player.get_length()
            current = self.player.get_time()

            if length > 0:
                if not self.seeking:
                    self.position.set(
                        max(0, min(100, current / length * 100))
                    )

                self.time_label.config(
                    text=f"{self.format_time(current)} / "
                         f"{self.format_time(length)}"
                )

            if self.player.get_state() == vlc.State.Ended:
                self.play_btn.config(text="Play")

        self.root.after(500, self.update_ui)

    def close(self):
        self.player.stop()
        self.player.release()
        self.instance.release()
        self.root.destroy()


if __name__ == "__main__":
    root = tk.Tk()
    app = TkVideoPlayer(root)
    root.mainloop()
