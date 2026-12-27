#!/usr/bin/env python3
"""Duas pessoas em instâncias da Godot por ENet, com o proxy de 100 ms no meio.

  two_players.py         um dia curto até o fim; salto acima de 0,5 m reprova
  two_players.py day     o dia 1 inteiro, 5 minutos (roda à parte, antes de fechar versão)
  two_players.py jump    desloca o convidado 3 m ou mais: o medidor tem de pegar
  two_players.py drops   cai o convidado e o dia segue; cai quem hospeda e o aviso aparece
  two_players.py four    quatro pessoas num dia curto; um salto reprova
  two_players.py late    o segundo entra com o dia aberto, o terceiro depois, e jogam dois dias
  two_players.py report  como o primeiro, mas salto só é relatado (CI: depende da máquina)

Cada instância é `driver.tscn`. Só encerra processos que ele mesmo criou.
"""

import os
import queue
import re
import signal
import socket
import subprocess
import sys
import threading
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROXY = os.path.join(ROOT, "tests", "e2e", "udp_proxy.py")
DELAY_MS = 50  # por sentido
ERRORS = re.compile(r"SCRIPT ERROR|previously freed|ERROR:|\[ERR\]")
# Quem hospeda ainda manda um passo a quem acabou de sair.
LEAVING_NOISE = "Unable to send packet on channel 0, max channels: 0"
STARTED = []


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


def spawn(*command):
    process = subprocess.Popen(
        command,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    STARTED.append(process)
    process.lines = queue.Queue()
    process.log = []

    def read():
        for line in process.stdout:
            process.log.append(line.rstrip())
            process.lines.put(line.strip())

    process.reader = threading.Thread(target=read, daemon=True)
    process.reader.start()
    return process


def expect(process, prefix, timeout=30.0):
    end = time.monotonic() + timeout
    while True:
        try:
            line = process.lines.get(timeout=max(0.0, end - time.monotonic()))
        except queue.Empty:
            tail = "\n".join(process.log[-15:])
            raise SystemExit(f"FALHOU: sem '{prefix}' em {timeout} s\n{tail}") from None
        if line.startswith(prefix):
            return


def game(*arguments):
    # 30000 quadros a 60 fps: a instância morre sozinha se este script for morto.
    scene = "res://tests/e2e/driver.tscn"
    command = ("godot", "--headless", "--path", ROOT, "--quit-after", "30000", scene)
    return spawn(*command, "--", *arguments)


def values(process, pattern):
    return [found.group(1) for line in process.log if (found := re.search(pattern, line))]


def open_room(*extra, guests=1):
    """Abre o proxy, quem hospeda e os convidados."""
    host_port, proxy_port = free_port(), free_port()
    proxy = spawn(
        sys.executable, "-u", PROXY, "--port", str(proxy_port),
        "--target", f"127.0.0.1:{host_port}", "--delay-ms", str(DELAY_MS),
    )  # fmt: skip
    expect(proxy, "proxy em")
    host = game("--host", f"--players={guests + 1}", f"--port={host_port}", *extra)
    expect(host, "E2E up")
    joined = [game("--join=127.0.0.1", f"--port={proxy_port}") for _ in range(guests)]
    for process in (host, *joined):
        expect(process, f"E2E day players={guests + 1}")
    return host, *joined


def late():
    """Quem chega com o dia aberto recebe o spa de agora e joga até o fim do dia 2."""
    seconds, days = 25, 2
    host_port, proxy_port = free_port(), free_port()
    proxy = spawn(
        sys.executable, "-u", PROXY, "--port", str(proxy_port),
        "--target", f"127.0.0.1:{host_port}", "--delay-ms", str(DELAY_MS),
    )  # fmt: skip
    expect(proxy, "proxy em")
    host = game("--host", "--players=1", f"--port={host_port}", f"--e2e-seconds={seconds}", f"--e2e-days={days}")
    expect(host, "E2E day players=1")
    joined, failures = [], []
    for crowd in (2, 3):
        time.sleep(4.0)
        guest = game("--join=127.0.0.1", f"--port={proxy_port}", f"--e2e-days={days}")
        for process in (host, *joined):
            expect(process, f"E2E crowd {crowd}")
        expect(guest, f"E2E day players={crowd}")
        # O relógio de quem chega já é o do dia em andamento, não o de um dia novo.
        clock = int(values(guest, r"E2E day .*clock=(\d+)")[0])
        print(f"pessoa {crowd} entrou com {clock} s de dia")
        if not 0 < clock < seconds - 3:
            failures.append(f"pessoa {crowd} entrou num dia com {clock} s, esperado o que já corria")
        joined.append(guest)
    found, jumps = judge(host, joined, 140.0, 2 * DELAY_MS, 1)
    failures += found
    for process in (host, *joined):
        if len(values(process, r"E2E result (.*)")) != days:
            failures.append(f"faltou resultado de um dos {days} dias")
    return failures, jumps


def play(limit, *extra, guests=1, least_taken=3):
    host, *joined = open_room(*extra, guests=guests)
    return judge(host, joined, limit, 2 * DELAY_MS, least_taken)


def judge(host, guests, limit, least_rtt, least_taken=3):
    """Espera o fim do dia e devolve as falhas e as linhas de salto de cada lado."""
    failures, jumps, results = [], [], []
    end = time.monotonic() + limit
    for role, process in (("host", host), *(("convidado", guest) for guest in guests)):
        try:
            code = process.wait(max(0.1, end - time.monotonic()))
        except subprocess.TimeoutExpired:
            process.kill()
            code = "tempo estourado"
        process.reader.join(5.0)
        if code != 0:
            failures.append(f"{role}: saiu com {code}")
        done = False  # o ruído de saída só se aceita depois de o dia acabar
        for line in process.log:
            done = done or line.startswith("E2E done")
            if ERRORS.search(line) and not (done and LEAVING_NOISE in line):
                failures.append(f"{role}: {line}")
            if "E2E FAIL" in line:
                failures.append(f"{role}: {line}")
            if "E2E SLOW" in line:
                print(f"{role}: {line}")
            if "E2E JUMP" in line:
                jumps.append(f"{role}: {line}")
        result = values(process, r"E2E result (.*)")
        results.append(result)
        # O último dia: no `late`, o primeiro é curto e começa com uma pessoa só.
        if not result or "served=0" in result[-1]:
            failures.append(f"{role}: o dia não terminou com gente atendida: {result}")
        elif "rooms=2 helpers=1" not in result[0]:
            failures.append(f"{role}: a obra ou a contratação pedida pelo convidado não aconteceu: {result}")
        # Sem isto, um convidado cujos pedidos nunca chegam passaria por prova.
        taken = values(process, r"E2E taken.* guest=(\d+)")
        if not taken or int(taken[0]) < least_taken:
            failures.append(f"{role}: o convidado pegou {taken} objetos, esperado ao menos {least_taken}")
        pings = values(process, r"E2E pings (\d+)")
        if pings != [str(1 + len(guests))]:
            failures.append(f"{role}: viu {pings} pessoas apontarem, esperado {1 + len(guests)}")
        worst = values(process, r"done worst=([\d.-]+)")
        raw = values(process, r"raw=([\d.-]+)")
        rtt = values(process, r"rtt_ms=(\d+)")
        frame = values(process, r"frame_ms=(\d+)")
        size = values(process, r"E2E bytes (\d+)")
        print(f"{role}: {result}, objetos pegos: {values(process, r'E2E taken (.*)')}")
        print(f"{role}: pior salto {worst} m na tela e {raw} m antes de suavizar, ida e volta {rtt} ms, maior quadro {frame} ms, maior estado {size} bytes")
        if role == "convidado" and (not rtt or int(rtt[0]) < least_rtt):
            failures.append(f"latência medida {rtt} ms, esperada ao menos {least_rtt} ms")
    if any(result != results[0] for result in results):
        failures.append(f"os lados terminaram diferentes: {results}")
    return failures, jumps


def drops():
    """Cada queda é um processo morto na hora, sem despedida."""
    failures = []
    host, guest = open_room("--e2e-seconds=25")
    time.sleep(8.0)
    guest.kill()
    expect(host, "E2E alone", 10.0)
    expect(host, "E2E result", 90.0)
    failures += [f"host: {line}" for line in host.log if "E2E FAIL" in line or "SCRIPT ERROR" in line]
    host, guest = open_room("--e2e-seconds=60")
    time.sleep(5.0)
    host.kill()
    killed = time.monotonic()
    expect(guest, "E2E notice", 10.0)
    print(f"aviso no convidado {time.monotonic() - killed:.1f} s depois da queda")
    guest.reader.join(5.0)
    notice = values(guest, r"E2E notice (.+)")
    if not notice:
        failures.append("convidado: aviso vazio")
    failures += [f"convidado: {line}" for line in guest.log if "SCRIPT ERROR" in line]
    return failures


def main():
    mode = " ".join(sys.argv[1:])
    if mode not in ("", "day", "jump", "drops", "four", "late", "report"):
        raise SystemExit(__doc__)
    started = time.monotonic()
    jumps = []
    try:
        if mode == "drops":
            failures = drops()
        elif mode == "late":
            failures, jumps = late()
        elif mode == "day":
            failures, jumps = play(430.0)
        elif mode == "four":
            # Quatro disputam as mesmas tarefas: cada um pega menos.
            failures, jumps = play(140.0, "--e2e-seconds=60", guests=3, least_taken=1)
        else:
            extra = ["--e2e-jump"] if mode == "jump" else []
            failures, jumps = play(110.0, "--e2e-seconds=35", *extra)
    finally:
        for process in STARTED:
            process.kill()
            process.wait()
    for line in jumps:
        print("SALTO:", line)
    if mode in ("", "day", "four", "late"):
        failures += jumps
    elif mode == "jump":
        for role in ("host", "convidado"):
            if not any(line.startswith(role) for line in jumps):
                failures.append(f"{role}: o medidor não pegou o salto proposital")
    for failure in failures:
        print("FALHOU:", failure)
    print(f"{'FALHOU' if failures else 'ok'} em {time.monotonic() - started:.0f} s")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    # Sem isso, SIGTERM pula o `finally` e deixa processos rodando.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    main()
