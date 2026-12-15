# Tars 子模块更新

下次更新时直接读取下方清单，无需先递归遍历仓库。每行是相对仓库根目录的完整路径，父仓库排在子仓库之前。清单于 2026-12-15 核对，共 14 个一级子模块和 29 个嵌套子模块。

- 逐项核对配置的远程分支，未指定分支时使用远程默认分支。保留本地修改和未推送的提交。
- 如果路径缺失、切换分支或更新前后某个仓库的 `.gitmodules` 有变化，核对受影响的子树并同步修订清单和数量。注意原先没有子模块的仓库也可能新增 `.gitmodules`。
- 需要提交时，按清单逆序处理各层子模块指针，最后处理根仓库。

## 子模块路径

```text
cpp
cpp/servant/protocol
docker
docs
docs_en
framework
framework/tarscpp
framework/tarscpp/servant/protocol
go
java
nodejs
nodejs/config
nodejs/deploy
nodejs/dyeing
nodejs/logs
nodejs/monitor
nodejs/node-agent
nodejs/nodetools-cli
nodejs/notify
nodejs/registry
nodejs/rpc
nodejs/stream
nodejs/utils
nodejs/winston-tars
php
php/tars-client
php/tars-config
php/tars-deploy
php/tars-extension
php/tars-log
php/tars-monitor
php/tars-registry
php/tars-report
php/tars-server
php/tars-utils
php/tars2php
protoc
python
python/tarscpp
python/tarscpp/servant/protocol
rust
tup
web
```
