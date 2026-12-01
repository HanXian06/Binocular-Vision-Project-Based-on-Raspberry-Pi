"""Davinci Lite dual OV5640 preview over 1000BASE-T (Python 3 + Tk)."""
import argparse
import queue
import socket
import struct
import threading
import time
import tkinter as tk
from pathlib import Path

WIDTH, HEIGHT = 512, 192
ROW_BYTES = WIDTH * 2
PIXEL = struct.Struct(">H")
PALETTE = [bytes(((i >> 11) * 255 // 31, ((i >> 5) & 63) * 255 // 63,
                  (i & 31) * 255 // 31)) for i in range(65536)]


def exchange(sock, request):
    for attempt in range(4):
        sock.send(request)
        deadline = time.monotonic() + 0.18
        while time.monotonic() < deadline:
            sock.settimeout(max(0.001, deadline - time.monotonic()))
            try:
                reply = sock.recv(2048)
            except socket.timeout:
                break
            if reply[:4] == request and len(reply) == (4 + ROW_BYTES if request[2] == 82 else 4):
                return reply[4:]
            if reply == request[:2] + b'B' + request[3:]:
                return None
    raise OSError("FPGA 未回复，请检查网卡地址、网线和预览 bit。")


def frames(sock):
    token = time.monotonic_ns() & 255 if hasattr(time, "monotonic_ns") else int(time.time()) & 255
    while True:
        token = (token + 1) & 255
        command = bytes((0x47, token))
        deadline = time.monotonic() + 4
        while True:
            exchange(sock, command + b'C\x00')
            first = exchange(sock, command + b'R\x00')
            if first is not None:
                break
            if time.monotonic() >= deadline:
                raise OSError("网口可达，等待双目帧超时。请核对摄像头连接和 Bank16。")
            time.sleep(0.025)
        rows = [first]
        for y in range(1, HEIGHT):
            row = exchange(sock, command + bytes((82, y)))
            if row is None:
                raise OSError("帧已切换，请只运行一个预览窗口。")
            rows.append(row)
        yield b''.join(rows)


def ppm(frame):
    return b'P6\n512 192\n255\n' + b''.join(PALETTE[p] for (p,) in PIXEL.iter_unpack(frame))


def connect(local):
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.bind((local, 0))
        sock.connect(('192.168.1.10', 1234))
    except OSError:
        sock.close()
        raise
    return sock


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--local', default='192.168.1.102')
    parser.add_argument('--check', metavar='PPM', help='save a live frame after verifying three transfers')
    args = parser.parse_args()
    if args.check:
        with connect(args.local) as sock:
            stream = frames(sock)
            for i in range(3):
                frame = next(stream)
                for eye in (0, 1):
                    pixels = b''.join(frame[y*ROW_BYTES+eye*WIDTH:y*ROW_BYTES+(eye+1)*WIDTH] for y in range(192))
                    print('frame', i+1, 'channel', eye+1, 'distinct RGB565 values', len(set(PIXEL.iter_unpack(pixels))))
            Path(args.check).write_bytes(ppm(frame))
        return
    root = tk.Tk()
    root.title('千兆 RGB565 双目预览 | 通道 1                通道 2')
    label = tk.Label(root)
    label.pack()
    status = tk.Label(root, text='正在连接开发板…')
    status.pack()
    inbox = queue.Queue(maxsize=1)
    stop = threading.Event()

    def worker():
        while not stop.is_set():
            try:
                with connect(args.local) as sock:
                    for frame in frames(sock):
                        if stop.is_set():
                            return
                        if not inbox.full():
                            inbox.put(ppm(frame))
            except OSError as err:
                if not inbox.full():
                    inbox.put(str(err))
                stop.wait(1)

    def update():
        try:
            item = inbox.get_nowait()
            if isinstance(item, str):
                status.configure(text=item)
            else:
                image = tk.PhotoImage(data=item, format='PPM').zoom(2)
                label.configure(image=image)
                label.image = image
                status.configure(text='双目实时预览  |  ' + time.strftime('%H:%M:%S'))
        except queue.Empty:
            pass
        root.after(30, update)

    threading.Thread(target=worker, daemon=True).start()
    root.after(0, update)
    root.mainloop()
    stop.set()


if __name__ == '__main__':
    main()

