## nettop


### nim 版本

```

nim --mm:orc --threads:off -d:release --passC:-flto --passL:-flto --passL:-s --passL:-static --opt:size c main

nim --mm:arc --threads:off -d:release --passC:-flto --passL:-flto --passL:-s --passL:-static --opt:size c main
```


### c 语言版本

```
gcc -static-libstdc++ -static-libgcc --static -Wl,-Bstatic,--gc-sections -Os -ffunction-sections -fdata-sections main.c -o nettop
```

### c++ 版本


```
g++ -std=c++20 -static-libstdc++ -static-libgcc --static -Wl,-Bstatic,--gc-sections -Os -ffunction-sections -fdata-sections main.cpp -o nettop
```

## 使用方法

release二进制为静态编译，在宿主机和docker内均可运行。

你还可以在宿主机上运行查看docker容器里的网络

加入到`~/.bashrc`
```bash
dockernettop() { nsenter -t $(docker inspect --format='{{.State.Pid}}' "$1") -n nettop; }
```


宿主机执行 `dockernettop <container_name_or_id>`

