#!/usr/bin/env python3
"""A bad network between the players and a server: UDP in the middle, with delay, jitter and losses in each direction. Only on this computer.
Usage: bad_line.py LISTEN SERVER DELAY_MS JITTER_MS LOSS_PERCENT SECONDS [DARK_FROM DARK_TO]    (dark: nothing passes at all)"""
import heapq, random, select, socket, sys, time
listen, server = int(sys.argv[1]), int(sys.argv[2])
delay, jitter, loss, secs = (float(x) for x in sys.argv[3:7])
dark = [float(x) for x in sys.argv[7:9]] or [1e9, 1e9]
random.seed(7)
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); front.bind(("127.0.0.1", listen))
backs, who, queue, n, start = {}, {}, [], 0, time.monotonic()
sizes, lost = [], 0
while (now := time.monotonic()) - start < secs:
    while queue and queue[0][0] <= now:
        _, _, sock, data, to = heapq.heappop(queue)
        try: sock.sendto(data, to)
        except OSError: pass
    ready, _, _ = select.select([front, *backs.values()], [], [], max(0.0, min(0.02, queue[0][0] - now if queue else 0.02)))
    for s in ready:
        try: data, addr = s.recvfrom(65535)
        except OSError: continue
        if s is front:
            if addr not in backs:
                b = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); b.bind(("127.0.0.1", 0)); backs[addr] = b; who[b] = addr
            out, to = backs[addr], ("127.0.0.1", server)
        else: out, to = front, who[s]
        sizes.append(len(data)); n += 1
        if random.random() * 100 < loss or dark[0] < now - start < dark[1]: lost += 1; continue
        heapq.heappush(queue, (now + max(0.0, delay + random.uniform(-jitter, jitter)) / 1000, n, out, data, to))
print(f"LINE packets={n} lost={lost} largest={max(sizes or [0])} over_1232={sum(x > 1232 for x in sizes)}")
