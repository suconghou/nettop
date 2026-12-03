import strutils, strformat, tables, os, times


type netItem = object
    name: string
    recv_bytes: int
    trans_bytes: int


proc readInfo(filename = "/proc/net/dev"): Table[string, netItem] =
    var netItems: Table[string, netItem];
    for line in filename.lines:
        let arr = line.split(":")
        if len(arr) != 2:
            continue;
        let parts = arr[1].splitWhitespace()
        if len(parts) != 16:
            continue;
        let name = arr[0].strip()
        let recv_bytes = parts[0].parseInt
        let trans_bytes = parts[8].parseInt
        if recv_bytes == 0 and trans_bytes == 0:
            continue;
        netItems[name] = netItem(name: name, recv_bytes: recv_bytes, trans_bytes: trans_bytes)
    return netItems;

proc prune(tbl: var Table[string, netItem], live: Table[string, netItem]) =
    var dead: seq[string]
    for name in tbl.keys:
        if not live.hasKey(name):
            dead.add(name)
    for name in dead:
        tbl.del(name)

proc main() =

    var netItemsLast: Table[string, netItem];
    var netItemsInit: Table[string, netItem];
    var init_clock: DateTime = now();
    var last_clock: DateTime = init_clock;
    var maxLen: int = 0;
    var empty = netItem();

    while true:
        let clock_now = now()
        let t = float((clock_now - last_clock).inMilliseconds)/1e3;
        let tt = float((clock_now - init_clock).inMilliseconds)/1e3;
        let netItemsCurrent = readInfo()
        prune(netItemsInit, netItemsCurrent)
        for ifname in netItemsCurrent.keys:
            if maxLen < ifname.len:
                maxLen = ifname.len
        write(stdout, "\ec")
        for name, item in netItemsCurrent:
            let lastItem = netItemsLast.getOrDefault(name, empty)
            let initItem = netItemsInit.getOrDefault(name, empty)
            var total_recv: float
            var total_trans: float
            var recv: float
            var trans: float
            var recv_speed: float
            var trans_speed: float
            var recv_avg_speed: float
            var trans_avg_speed: float

            let first = lastItem.name.isEmptyOrWhitespace or initItem.name.isEmptyOrWhitespace
            if not first:

                total_recv = float(item.recv_bytes-initItem.recv_bytes)/1024
                total_trans = float(item.trans_bytes-initItem.trans_bytes)/1024

                recv = float(item.recv_bytes - lastItem.recv_bytes)/1024
                trans = float(item.trans_bytes - lastItem.trans_bytes)/1024

                recv_speed = recv/t
                trans_speed = trans/t

                recv_avg_speed = total_recv/tt
                trans_avg_speed = total_trans/tt


            let total_recv_s = if total_recv > 1073741824: fmt"{total_recv/1024/1024/1024:.2f}TB" elif total_recv > 1048576: fmt"{total_recv/1024/1024:.2f}GB" else: fmt"{total_recv/1024:.2f}MB"
            let recv_avg_speed_s = if recv_avg_speed > 1024: fmt"{recv_avg_speed/1024:.1f}MB/S" else: fmt"{recv_avg_speed:.1f}KB/S"
            let recv_speed_s = if recv_speed > 1024: fmt"{recv_speed/1024:.1f}MB/S" else: fmt"{recv_speed:.1f}KB/S"
            let total_trans_s = if total_trans > 1073741824: fmt"{total_trans/1024/1024/1024:.2f}TB" elif total_trans > 1048576: fmt"{total_trans/1024/1024:.2f}GB" else: fmt"{total_trans/1024:.2f}MB"
            let trans_avg_speed_s = if trans_avg_speed > 1024: fmt"{trans_avg_speed/1024:.1f}MB/S" else: fmt"{trans_avg_speed:.1f}KB/S"
            let trans_speed_s = if trans_speed > 1024: fmt"{trans_speed/1024:.1f}MB/S" else: fmt"{trans_speed:.1f}KB/S"

            let boot_recv = float(item.recv_bytes)
            let boot_trans = float(item.trans_bytes)
            let boot_recv_s = if boot_recv > 1099511627776.0: fmt"{boot_recv/1024/1024/1024/1024:.2f}TB" elif boot_recv > 1073741824: fmt"{boot_recv/1024/1024/1024:.2f}GB" elif boot_recv > 1048576: fmt"{boot_recv/1024/1024:.2f}MB" else: fmt"{boot_recv/1024:.1f}KB"
            let boot_trans_s = if boot_trans > 1099511627776.0: fmt"{boot_trans/1024/1024/1024/1024:.2f}TB" elif boot_trans > 1073741824: fmt"{boot_trans/1024/1024/1024:.2f}GB" elif boot_trans > 1048576: fmt"{boot_trans/1024/1024:.2f}MB" else: fmt"{boot_trans/1024:.1f}KB"

            let str_recv = fmt"{total_recv_s:<11} {recv_avg_speed_s:<11} {recv_speed_s:<11}"
            let str_trans = fmt"{total_trans_s:<11} {trans_avg_speed_s:<11} {trans_speed_s:<11}"
            let name_pad = name.alignLeft(maxLen)
            echo &"\e[1;34m{name_pad}\e[00m  开机: \e[1;32m{boot_recv_s:>8}\e[00m \e[1;31m{boot_trans_s:>8}\e[00m 接收: \e[1;32m{str_recv}\e[00m 发送: \e[1;31m{str_trans}\e[00m"

        last_clock = clock_now
        netItemsLast = netItemsCurrent
        if netItemsInit.len < 1:
            netItemsInit = netItemsCurrent
            sleep(200)
        else:
            sleep(1000)


try:
    proc ctrlc() {.noconv.} =
        quit(0)
    setControlCHook(ctrlc)
    main()
except Exception:
    echo getCurrentExceptionMsg()
